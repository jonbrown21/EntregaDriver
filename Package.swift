// swift-tools-version: 5.9
import PackageDescription
import Foundation
let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().path
let package = Package(
    name: "EntregaDriver", platforms: [.macOS(.v13)],
    products: [.library(name: "EntregaDriver", targets: ["EntregaDriver"]),
               .executable(name: "entrega-driver", targets: ["EntregaDriverCLI"])],
    targets: [
        .target(name: "CEntregaUSB", publicHeadersPath: "include",
                linkerSettings: [.unsafeFlags(["-L", root + "/Vendor"]), .linkedLibrary("usb-1.0")]),
        .target(name: "EntregaDriver", dependencies: ["CEntregaUSB"],
                linkerSettings: [.unsafeFlags(["-Xlinker", "-rpath", "-Xlinker", root + "/Vendor"])]),
        .executableTarget(name: "EntregaDriverCLI", dependencies: ["EntregaDriver"]),

    ] + (FileManager.default.fileExists(atPath: root + "/Tests") ? [.testTarget(name: "EntregaDriverTests", dependencies: ["EntregaDriver"])] : []))
