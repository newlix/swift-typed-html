import Foundation
import SourceRules
import Testing

// Decision 46.

private let refusal =
  "target Site must build with warnings as errors (swiftSettings: [.treatAllWarnings(as: .error)]): a Words in a String interpolation is refused only as a warning"

private func manifest(_ settings: String, before: String = "") -> String {
  """
  // swift-tools-version: 6.2
  import PackageDescription
  \(before)
  let package = Package(
    name: "site",
    targets: [
      .target(name: "Kit"),
      .target(
        name: "Site", dependencies: ["Kit"]\(settings)),
    ]
  )
  """
}

@Test(arguments: [
  (", swiftSettings: [.treatAllWarnings(as: .error)]", ""),
  (
    ", swiftSettings: library",
    "let strict: [SwiftSetting] = [.treatAllWarnings(as: .error)]\nlet library = strict + [.treatWarning(\"ExplicitSendable\", as: .error)]"
  ),
  (", swiftSettings: [.treatWarning(\"DeprecatedDeclaration\", as: .error)]", ""),
  (", swiftSettings: [.unsafeFlags([\"-warnings-as-errors\"])]", ""),
])
func aTargetBuildingWithWarningsAsErrorsPasses(settings: String, before: String) {
  #expect(
    warningsAsErrors(manifest: manifest(settings, before: before), target: "Site") == .set)
}

@Test(arguments: [
  "",
  ", swiftSettings: [.treatAllWarnings(as: .warning)]",
  ", swiftSettings: [.treatWarning(\"ExplicitSendable\", as: .error)]",
  ", swiftSettings: [.unsafeFlags([\"-warnings-as-errors\"], .when(configuration: .debug))]",
  ", swiftSettings: [.treatAllWarnings(as: .error, .when(platforms: [.macOS]))]",
  ", swiftSettings: [.treatAllWarnings(as: .error), .treatWarning(\"DeprecatedDeclaration\", as: .warning)]",
  ", swiftSettings: settings()",
])
func aTargetBuildingWithoutWarningsAsErrorsIsRefusedAtItsName(settings: String) {
  #expect(
    warningsAsErrors(manifest: manifest(settings), target: "Site")
      == .refused(line: 9, text: refusal))
}

@Test func anotherTargetsSettingsDoNotCount() {
  let text = manifest("").replacingOccurrences(
    of: ".target(name: \"Kit\")",
    with: ".target(name: \"Kit\", swiftSettings: [.treatAllWarnings(as: .error)])")
  #expect(warningsAsErrors(manifest: text, target: "Site") == .refused(line: 9, text: refusal))
}

@Test func anAssignmentOverEveryTargetPasses() {
  let text =
    manifest("")
    + "\nfor target in package.targets {\n  target.swiftSettings = (target.swiftSettings ?? []) + [.treatAllWarnings(as: .error)]\n}\n"
  #expect(warningsAsErrors(manifest: text, target: "Site") == .set)
}

@Test func aLoopOverSomeTargetsDoesNotCount() {
  for loop in [
    "for target in package.targets where target.name == \"Kit\" {\n  target.swiftSettings = [.treatAllWarnings(as: .error)]\n}",
    "for target in package.targets {\n  if target.name == \"Kit\" { target.swiftSettings = [.treatAllWarnings(as: .error)] }\n}",
  ] {
    #expect(
      warningsAsErrors(manifest: manifest("") + "\n" + loop + "\n", target: "Site")
        == .refused(line: 9, text: refusal))
  }
}

@Test func aSettingsConstantIsNotAnAssignment() {
  let text = manifest(
    "", before: "let swiftSettings: [SwiftSetting] = [.treatAllWarnings(as: .error)]")
  #expect(warningsAsErrors(manifest: text, target: "Site") == .refused(line: 9, text: refusal))
}

@Test func aDependencyNamedByTargetIsNotItsDeclaration() {
  let text = manifest(", swiftSettings: [.treatAllWarnings(as: .error)]").replacingOccurrences(
    of: ".target(name: \"Kit\")",
    with: ".target(name: \"Kit\", dependencies: [.target(name: \"Site\")])")
  #expect(warningsAsErrors(manifest: text, target: "Site") == .set)
}

@Test func aTargetDeclaredWhereTheRuleDoesNotReadIsUnread() {
  let text = manifest("").replacingOccurrences(of: "name: \"Site\"", with: "name: siteName")
  #expect(warningsAsErrors(manifest: text, target: "Site") == .unread)
}

@Test func thisPackagesLibraryBuildsWithWarningsAsErrors() throws {
  let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    .deletingLastPathComponent()
  let text = try String(contentsOf: root.appending(path: "Package.swift"), encoding: .utf8)
  for target in ["TypedHTML", "SourceRules", "typedhtml-lint", "AcceptanceTests"] {
    #expect(warningsAsErrors(manifest: text, target: target) == .set, "\(target)")
  }
}

@Test func lintRefusesTheTargetAtTheManifestsLine() {
  let target = LintTarget(
    name: "Site", manifest: (path: "/p/Package.swift", text: manifest("")), config: .empty)
  let result = lint(
    [(path: "/p/Sources/Site/Page.swift", text: "func page() {}\n")], partSources: [],
    printsCounts: false, target: target)
  #expect(result.findings == ["/p/Package.swift:9: error: " + refusal])
}

@Test func aPassingRunSaysWhatItReadOfTheManifest() throws {
  let files = [(path: "/p/Sources/Site/Page.swift", text: "func page() {}\n")]
  let config = try LintConfig(
    "--exclude B.swift=generated\n--exclude A.swift=a fixture", file: "/p/typedhtml-lint.txt",
    pathKind: { _ in .file })
  let set = lint(
    files + [(path: "/p/A.swift", text: ""), (path: "/p/B.swift", text: "")], partSources: [],
    printsCounts: false,
    target: LintTarget(
      name: "Site",
      manifest: (
        path: "/p/Package.swift",
        text: manifest(", swiftSettings: [.treatAllWarnings(as: .error)]")
      ), config: config))
  #expect(
    set.output == [
      "typedhtml-lint: 1 files, largest body none, limit 100; 2 excluded (/p/A.swift: a fixture; /p/B.swift: generated); target Site builds with warnings as errors"
    ])
  let unread = lint(
    files, partSources: [], printsCounts: false,
    target: LintTarget(
      name: "Site",
      manifest: (
        path: "/p/Package.swift",
        text: manifest("").replacingOccurrences(of: "name: \"Site\"", with: "name: siteName")
      ), config: .empty))
  #expect(
    unread.output == [
      "typedhtml-lint: 1 files, largest body none, limit 100; target Site's settings not read: /p/Package.swift declares it other than as .target(name: \"Site\", …)"
    ])
}

@Test func aManifestWithoutItsTargetIsAUsageError() {
  #expect(throws: LintUsageError.commandLine("--manifest and --target go together: give both")) {
    try LintArguments(["--manifest", "Package.swift", "."])
  }
  #expect(throws: LintUsageError.commandLine("--manifest and --target go together: give both")) {
    try LintArguments(["--target", "Site", "."])
  }
}
