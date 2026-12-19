import XCTest
@testable import MeetingMe

final class MLXRuntimeTests: XCTestCase {
    func testInstallerUsesSharedRuntimeVersion() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let script = try String(contentsOf: root.appendingPathComponent("scripts/install-mlx.sh"), encoding: .utf8)
        XCTAssertTrue(script.contains("mlx-audio==\(MLXSpeech.audioVersion)"))
        XCTAssertTrue(script.contains("--runtime-only"))
        XCTAssertEqual(MLXSpeech.runtime.lastPathComponent, "mlx")
        for model in LocalModel.allCases {
            XCTAssertTrue(script.contains(model.rawValue))
        }
    }

    func testOlderOrIncompleteRuntimeNeedsUpdate() throws {
        let fm = FileManager.default
        let root = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? fm.removeItem(at: root) }
        XCTAssertFalse(MLXSpeech.needsUpgrade(at: root))
        let packages = root.appendingPathComponent("lib/python3.12/site-packages")
        func add(_ name: String) throws {
            let url = packages.appendingPathComponent(name)
            try fm.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Data().write(to: url)
        }
        try fm.createDirectory(at: root.appendingPathComponent("bin"), withIntermediateDirectories: true)
        try Data("uv = 0.13.9".utf8).write(to: root.appendingPathComponent("pyvenv.cfg"))
        try fm.createSymbolicLink(atPath: root.appendingPathComponent("bin/python").path, withDestinationPath: "/bin/sh")
        try add("mlx_audio-0.6.9.dist-info/METADATA")
        XCTAssertFalse(MLXSpeech.runtimeReady(at: root))
        XCTAssertTrue(MLXSpeech.needsUpgrade(at: root))
        try add("mlx_audio-\(MLXSpeech.audioVersion).dist-info/METADATA")
        XCTAssertFalse(MLXSpeech.runtimeReady(at: root))
        try add("mlx_audio/stt/models/cohere_asr_v2/alignment.py")
        XCTAssertTrue(MLXSpeech.runtimeReady(at: root))
        XCTAssertFalse(MLXSpeech.needsUpgrade(at: root))
    }
}
