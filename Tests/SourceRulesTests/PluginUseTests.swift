import SourceRules
import Testing

// Decision 47.

private let lintPlugin = ".plugin(name: \"TypedHTMLLint\", package: \"swift-typed-html\")"

private func read(_ manifest: String) -> [String] {
  manifestTargets(manifest).map { "\($0.name):\($0.line) \($0.lint)" }
}

@Test func eachTargetIsReadWithWhetherItAppliesThePlugin() {
  let text = """
    let package = Package(
      name: "site",
      targets: [
        .target(name: "Kit"),
        .executableTarget(name: "Server", plugins: [\(lintPlugin)]),
        .testTarget(
          name: "SiteTests",
          plugins: [\(lintPlugin)]),
        .plugin(name: "Gen", capability: .buildTool()),
        .macro(name: "Macros"),
      ]
    )
    """
  #expect(read(text) == ["Kit:4 omitted", "Server:5 applied", "SiteTests:7 applied"])
}

/// A constant `plugins:` names is read, and the constants it is built from.
@Test func aPluginsConstantIsRead() {
  let text = """
    let lint: [Target.PluginUsage] = [\(lintPlugin)]
    let all = lint + []
    let none: [Target.PluginUsage] = []
    let package = Package(
      name: "site",
      targets: [
        .target(name: "Kit", plugins: lint),
        .target(name: "Site", plugins: all),
        .target(name: "Tool", plugins: none),
      ]
    )
    """
  #expect(read(text) == ["Kit:7 applied", "Site:8 applied", "Tool:9 omitted"])
}

/// A constant named through its type is read as one; the member after it is no implicit member.
@Test func aConstantNamedThroughItsTypeIsRead() {
  let text = """
    enum Plugins { static let lint: [Target.PluginUsage] = [\(lintPlugin)] }
    let package = Package(
      name: "site",
      targets: [
        .target(name: "Site", plugins: Plugins.lint),
      ]
    )
    """
  #expect(read(text) == ["Site:5 applied"])
}

/// Only the target's own arguments count: not a dependency's or a product's `name:`, nor a nested list's.
@Test func aNameInsideNestedBracketsIsNotTheTargets() {
  let text = """
    let package = Package(
      name: "site",
      targets: [
        .target(
          name: "Site",
          dependencies: [.target(name: "Kit"), .product(name: "TypedHTML", package: "swift-typed-html")],
          swiftSettings: [.define("X", .when(platforms: [.linux]))]),
        .target(name: "Kit"),
      ]
    )
    """
  #expect(read(text) == ["Site:5 omitted", "Kit:8 omitted"])
}

/// Another plugin is not TypedHTMLLint, though its `package:` label is a name the manifest declares, and another
/// target applies it.
@Test func aTargetApplyingAnotherPluginOmitsIt() {
  let text = """
    let package = Package(
      name: "site",
      targets: [
        .target(name: "Site", plugins: [\(lintPlugin)]),
        .target(name: "Gen", plugins: [.plugin(name: "Other", package: "other")]),
      ]
    )
    """
  #expect(read(text) == ["Site:4 applied", "Gen:5 omitted"])
}

/// What the reader cannot follow it lets pass (decision 36): `plugins:` a function builds is unread, and a target
/// whose name is no literal is not listed.
@Test func whatTheReaderCannotFollowIsUnread() {
  let text = """
    let siteName = "Site"
    let package = Package(
      name: "site",
      targets: [
        .target(name: "Site", plugins: lintPlugins()),
        .target(name: siteName),
      ]
    )
    """
  #expect(read(text) == ["Site:5 unread"])
}

@Test func aLoopOverEveryTargetAppliesIt() {
  let text = """
    let package = Package(
      name: "site",
      targets: [
        .target(name: "Kit"),
      ]
    )
    for target in package.targets {
      target.plugins = (target.plugins ?? []) + [\(lintPlugin)]
    }
    """
  #expect(read(text) == ["Kit:4 applied"])
}

private let manifest = """
  let strict: [SwiftSetting] = [.treatAllWarnings(as: .error)]
  let lint: [Target.PluginUsage] = [\(lintPlugin)]
  let package = Package(
    name: "site",
    targets: [
      .target(name: "Kit"),
      .executableTarget(name: "Tool"),
      .target(name: "Site", swiftSettings: strict, plugins: lint),
      .testTarget(name: "SiteTests", swiftSettings: strict, plugins: lint),
    ]
  )
  """

private func run(_ target: String, config: String = "") throws -> LintResult {
  let parsed = try LintConfig(
    config, file: "/p/typedhtml-lint.txt", pathKind: { _ in .file },
    targets: manifestTargets(manifest))
  return lint(
    [(path: "/p/Sources/\(target)/Page.swift", text: "func page() {}\n")], partSources: [],
    printsCounts: false,
    target: LintTarget(
      name: target, manifest: (path: "/p/Package.swift", text: manifest), config: parsed))
}

private func refusal(_ target: String, line: Int) -> String {
  "/p/Package.swift:\(line): error: target \(target) builds without the TypedHTMLLint plugin: add plugins: [\(lintPlugin)], or name it in typedhtml-lint.txt as --unlinted \(target): <why it builds no page>"
}

/// The first target applying the plugin refuses each that does not, so a build prints each refusal once.
@Test func theFirstTargetApplyingThePluginRefusesEachTargetWithout() throws {
  #expect(try run("Site").findings == [refusal("Kit", line: 6), refusal("Tool", line: 7)])
  #expect(try run("SiteTests").findings == [])
}

@Test func anUnlintedTargetPassesAndTheSummaryNamesItWithItsReason() throws {
  let config = "--unlinted Tool: writes no page\n--unlinted Kit: reads files, builds no page\n"
  let site = try run("Site", config: config)
  #expect(site.findings == [])
  #expect(
    site.output == [
      "typedhtml-lint: 1 files, largest body none, limit 100; 2 unlinted (Kit: reads files, builds no page; Tool: writes no page); target Site builds with warnings as errors"
    ])
  #expect(
    try run("SiteTests", config: config).output == [
      "typedhtml-lint: 1 files, largest body none, limit 100; target SiteTests builds with warnings as errors"
    ])
}

@Test(arguments: [
  (
    "--unlinted Tool\n",
    "/p/typedhtml-lint.txt:1: error: --unlinted takes <target>: <reason>: say why the target builds no page"
  ),
  (
    "--unlinted Tool: \n",
    "/p/typedhtml-lint.txt:1: error: --unlinted takes <target>: <reason>: say why the target builds no page"
  ),
  (
    "--unlinted Tool: writes no page\n--unlinted Gone: moved\n",
    "/p/typedhtml-lint.txt:2: error: --unlinted Gone: no such target in the manifest"
  ),
  (
    "--unlinted Site: builds pages\n",
    "/p/typedhtml-lint.txt:1: error: --unlinted Site: Site applies the TypedHTMLLint plugin; delete this line"
  ),
])
func anUnlintedLineIsRefusedAtItsPlace(text: String, refusal: String) {
  let error = #expect(throws: LintUsageError.self) { try run("Site", config: text) }
  #expect(error?.description == refusal)
}
