// swift-tools-version: 6.2
import PackageDescription

let strict: [SwiftSetting] = [.treatAllWarnings(as: .error)]

let package = Package(
  name: "swift-typed-html",
  products: [
    .library(name: "TypedHTML", targets: ["TypedHTML"])
  ],
  targets: [
    .target(name: "TypedHTML", swiftSettings: strict),
    .executableTarget(name: "generate", swiftSettings: strict),
    .testTarget(name: "TypedHTMLTests", dependencies: ["TypedHTML"], swiftSettings: strict),
    .testTarget(name: "GenerateTests", dependencies: ["generate"], swiftSettings: strict),
  ]
)
