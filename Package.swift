// swift-tools-version:5.9
import PackageDescription

let package = Package(
  name: "MenuReader",
  defaultLocalization: "en",
  platforms: [
    .macOS(.v13)
  ],
  products: [
    .library(name: "MenuReaderCore", targets: ["MenuReaderCore"]),
    .executable(name: "MenuReader", targets: ["MenuReader"]),
  ],
  dependencies: [
    .package(url: "https://github.com/sindresorhus/KeyboardShortcuts", from: "2.0.0")
  ],
  targets: [
    .target(
      name: "MenuReaderCore",
      path: "Sources/MenuReaderCore"
    ),
    .executableTarget(
      name: "MenuReader",
      dependencies: ["MenuReaderCore", "KeyboardShortcuts"],
      path: "Sources/MenuReader",
      exclude: ["Info.plist", "MenuReader.entitlements"],
      resources: [.process("Resources")]
    ),
    .testTarget(
      name: "MenuReaderCoreTests",
      dependencies: ["MenuReaderCore"],
      path: "Tests/MenuReaderCoreTests"
    ),
    .testTarget(
      name: "MenuReaderTests",
      dependencies: ["MenuReader", "MenuReaderCore"],
      path: "Tests/MenuReaderTests",
      resources: [.process("Resources")]
    ),
  ]
)
