// swift-tools-version: 6.2
import PackageDescription

let strict: [SwiftSetting] = [.treatAllWarnings(as: .error)]
// Decision 35: the compiler requires each public type of the library to say whether it is Sendable.
let library = strict + [.treatWarning("ExplicitSendable", as: .error)]

let package = Package(
  name: "swift-typed-html",
  // Hx's timings are the standard library's Duration, which macOS has from 13 (DESIGN.md decision 27).
  platforms: [.macOS(.v13)],
  products: [
    .library(name: "TypedHTML", targets: ["TypedHTML"])
  ],
  targets: [
    .target(name: "TypedHTML", swiftSettings: library),
    .executableTarget(name: "generate", swiftSettings: strict),
    .testTarget(name: "TypedHTMLTests", dependencies: ["TypedHTML"], swiftSettings: strict),
    .testTarget(name: "GenerateTests", dependencies: ["generate"], swiftSettings: strict),
    .testTarget(name: "SourceRulesTests", swiftSettings: strict),
  ]
)
