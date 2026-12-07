// swift-tools-version: 6.2
import Foundation
import PackageDescription

// Keep the standard app dependency-free. The optional Core ML build uses
// only FluidAudio's Swift and C targets, without its speech synthesis binaries.
let src = "Vendor/FluidAudio/Sources"
let local = FileManager.default.fileExists(atPath: src + "/FluidAudio/ModelNames.swift")
var targets: [Target] = [
    .executableTarget(
        name: "MeetingMe", dependencies: local ? ["FluidAudio"] : [],
        swiftSettings: [.swiftLanguageMode(.v5)]),
    .testTarget(name: "MeetingMeTests", dependencies: ["MeetingMe"], swiftSettings: [.swiftLanguageMode(.v5)]),
]
if local {
    targets += [
        .target(name: "FastClusterWrapper", path: src + "/FastClusterWrapper", publicHeadersPath: "include"),
        .target(name: "MachTaskSelfWrapper", path: src + "/MachTaskSelfWrapper", publicHeadersPath: "include"),
        .target(
            name: "FluidAudio", dependencies: ["FastClusterWrapper", "MachTaskSelfWrapper"],
            path: src + "/FluidAudio", exclude: ["ASR/Parakeet/Unified/benchmark.md"],
            resources: [.process("TTS/LuxTts/G2p/Resources")], swiftSettings: [.unsafeFlags(["-suppress-warnings"])]
        ),
    ]
}
let package = Package(name: "MeetingMe", platforms: [.macOS("26.4")], targets: targets, cxxLanguageStandard: .cxx17)
