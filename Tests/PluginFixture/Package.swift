// swift-tools-version: 6.2
import PackageDescription

let package = Package(
  name: "plugin-fixture",
  platforms: [.macOS(.v13)],
  dependencies: [.package(name: "swift-typed-html", path: "../..")],
  targets: [
    .target(name: "Kit", dependencies: [.product(name: "TypedHTML", package: "swift-typed-html")]),
    .target(
      name: "Site",
      dependencies: ["Kit", .product(name: "TypedHTML", package: "swift-typed-html")],
      plugins: [.plugin(name: "TypedHTMLLint", package: "swift-typed-html")]),
    .target(
      name: "Settled",
      dependencies: [.product(name: "TypedHTML", package: "swift-typed-html")],
      swiftSettings: [.treatAllWarnings(as: .error)],
      plugins: [.plugin(name: "TypedHTMLLint", package: "swift-typed-html")]),
    .executableTarget(name: "Tool"),
  ]
)
