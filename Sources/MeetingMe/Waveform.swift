import AVFoundation
import SwiftUI

enum Peaks {
    static func read(_ urls: [URL], bins: Int = 600) throws -> [Float] {
        var peaks = [Float](repeating: 0, count: bins)
        for url in urls where FileManager.default.fileExists(atPath: url.path) {
            let file = try AVAudioFile(forReading: url)
            guard file.length > 0, let b = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: 32768)
            else { continue }
            while file.framePosition < file.length {
                try Task.checkCancellation()
                let start = file.framePosition
                try file.read(into: b, frameCount: b.frameCapacity)
                guard b.frameLength > 0, let samples = b.floatChannelData?[0] else { break }
                for i in 0..<Int(b.frameLength) {
                    let j = min(bins - 1, Int((start + Int64(i)) * Int64(bins) / file.length))
                    peaks[j] = max(peaks[j], abs(samples[i]))
                }
            }
        }
        return peaks
    }
}
struct Waveform: View {
    let meeting: Meeting
    @ObservedObject var player: Playback
    var lang: AppLanguage = L10n.current
    @State private var values = [Float]()
    var body: some View {
        GeometryReader { geo in
            Canvas { ctx, size in
                let mid = size.height / 2, progress = player.position / max(0.001, player.duration)
                let width = size.width / CGFloat(max(1, values.count))
                for (i, value) in values.enumerated() {
                    let h = max(1, mid * CGFloat(sqrt(min(1, value))))
                    let x = CGFloat(i) * width
                    ctx.fill(
                        Path(CGRect(x: x, y: mid - h, width: max(1, width * 0.82), height: h * 2)),
                        with: .color(x <= progress * size.width ? .jade : .secondary.opacity(0.65)))
                }
                ctx.fill(
                    Path(CGRect(x: progress * size.width, y: 0, width: 2, height: size.height)),
                    with: .color(.primary))
            }.contentShape(Rectangle()).gesture(
                DragGesture(minimumDistance: 0).onChanged { event in
                    player.seek(player.duration * min(1, max(0, event.location.x / max(1, geo.size.width))))
                })
        }.frame(height: 48).accessibilityLabel(tr("录音波形，点击或拖动定位", en: "Audio waveform, click or drag to seek", fr: "Forme d'onde audio, cliquer ou glisser pour avancer", es: "Forma de onda del audio, haz clic o arrastra para buscar", in: lang))
            .task(id: meeting.id) {
                values = []
                let urls = meeting.mode.sources.map(meeting.audio)
                let task = Task.detached(priority: .utility) { try Peaks.read(urls) }
                let result = await withTaskCancellationHandler {
                    try? await task.value
                } onCancel: {
                    task.cancel()
                }
                if !Task.isCancelled { values = result ?? [] }
            }
    }
}
