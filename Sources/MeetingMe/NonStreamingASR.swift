import Foundation

/// A whole-utterance model may punctuate every preview, even mid-word.
/// Only advance the audio cursor at a pause or a verified word boundary.
enum NonStreamingASR {
    static let defaultSeconds = 20
    static let segmentRange = 5...30
    static func clampedSeconds(_ value: Int) -> Int {
        min(segmentRange.upperBound, max(segmentRange.lowerBound, value))
    }

    /// Opt in per backend. Existing chunked and native streaming backends keep their own policies.
    struct Profile {
        let firstMS: Int
        let intervalMS: Int
        let cooldownMS: Int
        let wordTimestamps: Bool
        var useVAD = false
        var segmentSeconds = NonStreamingASR.defaultSeconds
    }

    /// Recording imports decode each chunk once, with no previews or live alignment.
    static func transcribeFile(_ frames: AsyncStream<Frame>, emit: @escaping Emit,
                               commit: @escaping @MainActor (Double) -> Void, infer: Infer) async throws {
        var pcm = Data(), quiet = 0, start = 0.0, active = false
        func flush(_ end: Double) async throws {
            let text = try await infer(pcm, false).text.clean
            try Task.checkCancellation()
            await emit(text, start, true)
            await commit(end)
            pcm.removeAll(keepingCapacity: true)
            active = false
            quiet = 0
        }
        for await frame in frames {
            try Task.checkCancellation()
            let voiced = frame.data.level > 0.002
            if !active && !voiced {
                pcm.append(frame.data)
                pcm = Data(pcm.suffix(9600))
                continue
            }
            if !active {
                active = true
                start = max(0, frame.start - Double(pcm.count) / Double(rate))
            }
            pcm.append(frame.data)
            quiet = voiced ? 0 : quiet + frame.data.count
            if quiet >= 19200 || pcm.count >= 800000 { try await flush(frame.end) }
        }
        try Task.checkCancellation()
        if active { try await flush(start + Double(pcm.count) / Double(rate)) }
    }

    struct Result: Decodable {
        struct Word: Decodable {
            let word: String
            let start: Double
            let end: Double
        }
        let text: String
        var words: [Word] = []
    }
    typealias Infer = (Data, Bool) async throws -> Result
    static let rate = 32000

    static func complete(_ text: String) -> Bool {
        guard TranslationSentenceStitcher.isCompleteSentence(text) else { return false }
        let tokens = text.lowercased().split(whereSeparator: { $0.isWhitespace })
        guard let last = tokens.last else { return false }
        // Titles, initials and trailing connectives are particularly common in EN/FR meetings.
        if last.hasSuffix(".") {
            if ["etc.", "ex.", "janv.", "févr.", "avr.", "juil.", "sept.", "oct.", "nov.", "déc.",
                "mlle.", "p.", "pp.", "vol.", "a.m.", "p.m.", "u.s.", "u.k."].contains(last) { return false }
            if last.count == 2, last.first?.isASCII == true, last.first?.isLetter == true { return false }
            if tokens.count > 1 && ["the.", "a.", "and.", "or.", "but.", "to.", "of.", "for.", "with.",
                "le.", "la.", "les.", "de.", "du.", "des.", "et.", "ou.", "que.", "pour.", "avec.", "mais."].contains(last) { return false }
        }
        return true
    }

    static func firstSentence(_ text: String) -> String? {
        let segments = TranslationSentenceStitcher.splitSentences(text, minSegmentChars: 1)
        guard segments.count > 1, let first = segments.first, complete(first),
              text.hasPrefix(first), segments[1].count >= 2 else { return nil }
        return first
    }

    static func cut(_ result: Result, previous: String, duration: Double) -> (String, Int)? {
        // Local agreement with right context on both passes. Reject uncertain alignments.
        guard let head = firstSentence(previous), head == firstSentence(result.text) else { return nil }
        func key(_ value: String) -> String { value.lowercased().filter { $0.isLetter || $0.isNumber } }
        let target = key(head)
        guard !target.isEmpty, result.words.count > 1,
              key(result.words.map(\.word).joined()) == key(result.text) else { return nil }
        var matched = ""
        for i in 0..<(result.words.count - 1) {
            let word = result.words[i]
            matched += key(word.word)
            if matched != target { continue }
            let next = result.words[i + 1]
            guard word.end > 0.25, next.start >= word.end, next.start < duration - 0.32 else { return nil }
            let boundary = (word.end + next.start) / 2
            return (head, Int(boundary * 16000) * 2)
        }
        return nil
    }

    static func run(_ frames: AsyncStream<Frame>, profile: Profile?, automatic: Bool,
                    emit: @escaping Emit, commit: @escaping @MainActor (Double) -> Void,
                    warn: @escaping Notice = { _ in }, infer: Infer) async throws {
        guard let profile else {
            return try await transcribeFile(frames, emit: emit, commit: commit, infer: infer)
        }
        var detector: SpeechActivity?
        func fallBackToLevel() async {
            detector = nil
            await warn(tr("人声检测不可用，已改用音量判断停顿。", en: "VAD unavailable. Using audio levels for pauses.",
                          fr: "Détection vocale indisponible. Pauses détectées par le volume.",
                          es: "VAD no disponible. Las pausas se detectan por volumen."))
        }
        if profile.useVAD {
            do { detector = try SpeechActivity() } catch { await fallBackToLevel() }
        }
        let maxBytes = clampedSeconds(profile.segmentSeconds) * rate
        // Previous audio also counts against the 35 s encoder window.
        let contextLimit = min(6 * rate, 34 * rate - maxBytes)
        let first = (automatic ? 1200 : profile.firstMS) * rate / 1000
        let step = profile.intervalMS * rate / 1000
        var pcm = Data(), quiet = 0, start = 0.0, active = false
        enum Pause { case listening, needsConfirmation, stable, revised }
        var next = first, previous = "", pause = Pause.listening
        func words(_ text: String) -> String {
            text.lowercased().filter { $0.isLetter || $0.isNumber }
        }
        var resume = ContinuousClock.now
        var lastText = "", lastVoicedSize = -1
        // Keep one short confirmed sentence as acoustic context for names and liaison.
        // Never re-emit its text. If the prefix changes, retry with uncommitted audio alone.
        var context = Data(), confirmed = ""
        func decode(_ aligned: Bool = false) async throws -> Result {
            try Task.checkCancellation()
            let result: Result
            if !context.isEmpty {
                let full = try await infer(context + pcm, aligned)
                let tail = String(full.text.dropFirst(confirmed.count)).clean
                if full.text.hasPrefix(confirmed), !tail.isEmpty {
                    let offset = Double(context.count) / Double(rate)
                    let words = full.words.filter { $0.start >= offset - 0.04 }.map {
                        Result.Word(word: $0.word, start: $0.start - offset, end: $0.end - offset)
                    }
                    result = Result(text: tail, words: words)
                } else {
                    context = Data()
                    try Task.checkCancellation()
                    result = try await infer(pcm, aligned)
                }
            } else {
                result = try await infer(pcm, aligned)
            }
            try Task.checkCancellation()
            lastVoicedSize = pcm.count - quiet
            lastText = result.text.clean
            return result
        }
        func finish(_ end: Double) async throws {
            guard active else { return }
            if lastVoicedSize != pcm.count - quiet || lastText.isEmpty { _ = try await decode() }
            await emit(lastText, start, true)
            await commit(end)
            context = Data(); confirmed = ""
            pcm.removeAll(keepingCapacity: true)
            quiet = 0; active = false; pause = .listening
            previous = ""; lastText = ""; lastVoicedSize = -1; next = first
        }
        func consume(_ frame: Frame, voiced: Bool) async throws {
            if !active && !voiced {
                pcm.append(frame.data)
                pcm = Data(pcm.suffix(9600))
                return
            }
            if !active {
                active = true
                start = max(0, frame.start - Double(pcm.count) / Double(rate))
            }
            pcm.append(frame.data)
            quiet = voiced ? 0 : quiet + frame.data.count
            if voiced { pause = .listening }
            // The legacy level-only path also prefers a pause after 12 seconds.
            if quiet >= 48000 || pcm.count >= maxBytes || (detector == nil && pcm.count >= 384000 && quiet >= 25600) {
                try await finish(frame.end)
                return
            }
            if quiet >= 11200 && pause == .listening {
                _ = try await decode()
                // Ignore changes in case or punctuation. New words at the pause
                // deserve a second pass before committing a translation.
                pause = detector != nil && words(lastText) != words(previous) ? .needsConfirmation : .stable
                // A hesitation can produce identical false punctuation on consecutive passes.
                if lastText != previous { await emit(lastText, start, false) }
                previous = lastText
            }
            if quiet >= 25600 && pause == .needsConfirmation {
                _ = try await decode()
                pause = words(lastText) == words(previous) ? .stable : .revised
                if lastText != previous { await emit(lastText, start, false) }
                previous = lastText
            }
            if quiet >= 25600 && pause == .stable && complete(lastText) {
                try await finish(frame.end)
                return
            }
            guard voiced, pcm.count >= next, ContinuousClock.now >= resume else { return }
            let align = profile.wordTimestamps && pcm.count >= 96000 && firstSentence(previous) != nil
            let result = try await decode(align)
            if align, let (head, bytes) = cut(result, previous: previous, duration: Double(pcm.count) / Double(rate)) {
                let headStart = start
                start += Double(bytes) / Double(rate)
                let tailStart = start
                let tail = String(result.text.dropFirst(head.count)).clean
                // Publish both halves in one main-actor turn so the overlay never loses the tail.
                await MainActor.run {
                    emit(head, headStart, true)
                    commit(tailStart)
                    if !tail.isEmpty { emit(tail, tailStart, false) }
                }
                context = bytes <= contextLimit ? Data(pcm.prefix(bytes)) : Data()
                confirmed = head
                pcm = Data(pcm.dropFirst(bytes))
                lastText = tail
                lastVoicedSize = -1
                previous = tail
            }
            if lastText != previous { await emit(lastText, start, false) }
            previous = lastText
            next = pcm.count + step
            // After slow inference, drain buffered audio before another preview.
            resume = .now.advanced(by: .milliseconds(profile.cooldownMS))
        }
        for await frame in frames {
            try Task.checkCancellation()
            var voiced: Bool
            do {
                voiced = try detector?.containsSpeech(frame.data) ?? (frame.data.level > 0.002)
            } catch {
                await fallBackToLevel()
                voiced = frame.data.level > 0.002
            }
            if pcm.count + frame.data.count <= maxBytes {
                try await consume(frame, voiced: voiced)
                continue
            }
            // Split a capture callback crossing the cap without losing its remainder.
            var remaining = frame.data
            while !remaining.isEmpty {
                let length = min(remaining.count, maxBytes - pcm.count)
                let end = frame.end - Double(remaining.count - length) / Double(rate)
                try await consume(Frame(data: Data(remaining.prefix(length)), end: end), voiced: voiced)
                remaining.removeFirst(length)
            }
        }
        try Task.checkCancellation()
        try await finish(start + Double(pcm.count) / Double(rate))
    }
}
