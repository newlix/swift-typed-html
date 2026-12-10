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
    warningsAsErrorsRefusal(manifest: manifest(settings, before: before), target: "Site") == nil)
}

@Test(arguments: [
  "",
  ", swiftSettings: [.treatAllWarnings(as: .warning)]",
  ", swiftSettings: [.treatWarning(\"ExplicitSendable\", as: .error)]",
  ", swiftSettings: [.unsafeFlags([\"-warnings-as-errors\"], .when(configuration: .debug))]",
  ", swiftSettings: [.treatAllWarnings(as: .error, .when(platforms: [.macOS]))]",
  ", swiftSettings: [.treatAllWarnings(as: .error), .treatWarning(\"DeprecatedDeclaration\", as: .warning)]",
])
func aTargetBuildingWithoutWarningsAsErrorsIsRefusedAtItsName(settings: String) {
  let got = warningsAsErrorsRefusal(manifest: manifest(settings), target: "Site")
  #expect(got?.line == 9)
  #expect(got?.text == refusal)
}

@Test func anotherTargetsSettingsDoNotCount() {
  let text = manifest("").replacingOccurrences(
    of: ".target(name: \"Kit\")",
    with: ".target(name: \"Kit\", swiftSettings: [.treatAllWarnings(as: .error)])")
  #expect(warningsAsErrorsRefusal(manifest: text, target: "Site")?.text == refusal)
}

@Test func anAssignmentOverEveryTargetPasses() {
  let text =
    manifest("")
    + "\nfor target in package.targets {\n  target.swiftSettings = (target.swiftSettings ?? []) + [.treatAllWarnings(as: .error)]\n}\n"
  #expect(warningsAsErrorsRefusal(manifest: text, target: "Site") == nil)
}

@Test func aLoopOverSomeTargetsDoesNotCount() {
  for loop in [
    "for target in package.targets where target.name == \"Kit\" {\n  target.swiftSettings = [.treatAllWarnings(as: .error)]\n}",
    "for target in package.targets {\n  if target.name == \"Kit\" { target.swiftSettings = [.treatAllWarnings(as: .error)] }\n}",
  ] {
    #expect(
      warningsAsErrorsRefusal(manifest: manifest("") + "\n" + loop + "\n", target: "Site")?.text
        == refusal)
  }
}

@Test func aSettingsConstantIsNotAnAssignment() {
  let text = manifest(
    "", before: "let swiftSettings: [SwiftSetting] = [.treatAllWarnings(as: .error)]")
  #expect(warningsAsErrorsRefusal(manifest: text, target: "Site")?.text == refusal)
}

@Test func aDependencyNamedByTargetIsNotItsDeclaration() {
  let text = manifest(", swiftSettings: [.treatAllWarnings(as: .error)]").replacingOccurrences(
    of: ".target(name: \"Kit\")",
    with: ".target(name: \"Kit\", dependencies: [.target(name: \"Site\")])")
  #expect(warningsAsErrorsRefusal(manifest: text, target: "Site") == nil)
}

@Test func aTargetDeclaredWhereTheRuleDoesNotReadPasses() {
  let text = manifest("").replacingOccurrences(of: "name: \"Site\"", with: "name: siteName")
  #expect(warningsAsErrorsRefusal(manifest: text, target: "Site") == nil)
}

@Test func thisPackagesLibraryBuildsWithWarningsAsErrors() throws {
  let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    .deletingLastPathComponent()
  let text = try String(contentsOf: root.appending(path: "Package.swift"), encoding: .utf8)
  for target in ["TypedHTML", "SourceRules", "typedhtml-lint", "TypedHTMLTests"] {
    #expect(warningsAsErrorsRefusal(manifest: text, target: target) == nil, "\(target)")
  }
}

@Test func lintRefusesTheTargetAtTheManifestsLine() throws {
  let arguments = try LintArguments(["--manifest", "/p/Package.swift", "--target", "Site", "."])
  let result = try lint(
    [(path: "/p/Sources/Site/Page.swift", text: "func page() {}\n")], arguments, partSources: [],
    config: .empty, manifest: (path: "/p/Package.swift", text: manifest("")))
  #expect(result.findings == ["/p/Package.swift:9: error: " + refusal])
}

@Test func aManifestWithoutItsTargetIsAUsageError() {
  #expect(throws: LintUsageError(description: "--manifest and --target go together: give both")) {
    try LintArguments(["--manifest", "Package.swift", "."])
  }
}
