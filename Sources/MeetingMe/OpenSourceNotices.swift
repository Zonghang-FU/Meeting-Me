import SwiftUI

struct OpenSourceNotices: View {
    let language: AppLanguage
    @State private var files = [URL]()

    private var creditLanguage: AppLanguage { language.resolved == .zh ? .zh : .en }

    var body: some View {
        Section(tr("开源许可与致谢", en: "Open Source Licenses & Credits", in: creditLanguage)) {
            if creditLanguage == .zh {
                Text("致敬开源精神。衷心感谢 **NVIDIA**、**Hugging Face**、**阿里巴巴通义千问团队**、**腾讯混元开源团队**、**Cohere**、[**llama.cpp**](https://github.com/ggml-org/llama.cpp) 和 [**FluidAudio**](https://github.com/FluidInference/FluidAudio)，让端侧智能成为可能。")
                Text("**特别感谢 Xirui ZHANG**，谢谢你在我熬夜修复 Bug 时没有拔掉电源。")
            } else {
                Text("Dedicated to the open-source spirit—heartfelt thanks to **NVIDIA**, **Hugging Face**, the **Alibaba Qwen** team, the **Tencent Hunyuan** open-source team, **Cohere**, [**llama.cpp**](https://github.com/ggml-org/llama.cpp), and [**FluidAudio**](https://github.com/FluidInference/FluidAudio) for making on-device intelligence possible.")
                Text("**Special thanks to Xirui ZHANG:** thank you for not unplugging the power while I stayed up late fixing bugs.")
            }
            Text("[Sonora](https://github.com/dignifiedquire/sonora) · WebRTC AEC3 · BSD-3-Clause\n[Silero VAD](https://github.com/snakers4/silero-vad) · MIT\n[MLX](https://github.com/ml-explore/mlx) · [MLX Audio](https://github.com/Blaizzy/mlx-audio) · [Transformers](https://github.com/huggingface/transformers) · [uv](https://github.com/astral-sh/uv)")
            Text(tr("单独下载的模型和运行环境适用各自的许可证。",
                    en: "Separately downloaded models and runtimes have their own licenses.", in: creditLanguage))
                .font(.caption).foregroundStyle(.secondary)
            ForEach(files, id: \.self) { url in
                LicenseNotice(url: url, language: creditLanguage)
            }
        }
        .task {
            guard let root = Bundle.main.resourceURL else { return }
            let fm = FileManager.default
            files = ["Meeting-Me-LICENSE.txt", "LICENSE", "Silero-VAD-LICENSE.txt", "Sonora-LICENSE.txt"]
                .map { root.appendingPathComponent($0) }.filter { fm.fileExists(atPath: $0.path) }
            let folder = root.appendingPathComponent("ThirdPartyLicenses")
            if let entries = fm.enumerator(at: folder, includingPropertiesForKeys: [.isRegularFileKey], options: .skipsHiddenFiles) {
                files += entries.compactMap { item -> URL? in
                    guard let url = item as? URL, (try? url.resourceValues(forKeys: [.isRegularFileKey]))?.isRegularFile == true else { return nil }
                    return url
                }.sorted { $0.path < $1.path }
            }
        }
    }
}

private struct LicenseNotice: View {
    let url: URL
    let language: AppLanguage
    @State private var expanded = false
    @State private var content = ""

    private var title: String {
        switch url.lastPathComponent {
        case "Meeting-Me-LICENSE.txt": return "Meeting Me · GPL-3.0-only"
        case "LICENSE": return "FluidAudio · Apache-2.0"
        case "Silero-VAD-LICENSE.txt": return "Silero VAD · MIT"
        case "Sonora-LICENSE.txt": return "Sonora · BSD-3-Clause"
        default: return url.path.components(separatedBy: "ThirdPartyLicenses/").last ?? url.lastPathComponent
        }
    }

    var body: some View {
        DisclosureGroup(title, isExpanded: $expanded) {
            ScrollView {
                Text(verbatim: content).font(.caption.monospaced()).textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(height: 220)
        }
        .onChange(of: expanded) { _, open in
            guard open, content.isEmpty else { return }
            content = (try? String(contentsOf: url, encoding: .utf8)) ??
                tr("无法读取许可证", en: "Unable to read license", in: language)
        }
    }
}
