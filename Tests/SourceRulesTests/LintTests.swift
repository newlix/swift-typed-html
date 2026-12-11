import Foundation
import SourceRules
import Testing

// Decision 40: the tool's command line, its config, the part it names, and the rules over a consumer's sources.

private let usageLine =
  "usage: typedhtml-lint [--counts] [--parts-from <path>]... [--manifest <path> --target <name>] <path>..."

@Test(arguments: [
  (["Sources"], nil),
  (["--counts", "Sources", "Tests"], nil),
  (["--parts-from", "Sources/Kit", "Tests"], nil),
  (
    ["Tests", "--parts-from"],
    "typedhtml-lint: --parts-from takes the path of a file or folder whose parts count"
  ),
  (["--counts"], usageLine),
])
func theToolsArgumentsAreReadOrRefused(arguments: [String], refusal: String?) {
  do {
    _ = try LintArguments(arguments)
    #expect(refusal == nil)
  } catch {
    #expect(error.description == refusal)
  }
}

/// The options a run takes from typedhtml-lint.txt alone, --help and a mistyped one are named, with the usage below.
@Test(arguments: ["--example", "--exclude", "--config", "--help", "--limit"])
func anUnknownOptionIsNamedWithTheUsage(option: String) {
  #expect(throws: (any Error).self) { try LintArguments([option, "x", "Sources"]) }
  do {
    _ = try LintArguments([option, "x", "Sources"])
  } catch {
    #expect(error.description == "typedhtml-lint: unknown option \(option)\n" + usageLine)
  }
}

@Test func theConfigIsTheFileBesideTheManifest() {
  #expect(configPath(manifest: "/work/site/Package.swift") == "/work/site/typedhtml-lint.txt")
  #expect(configPath(manifest: "Package.swift") == "typedhtml-lint.txt")
}

private func pathKind(_ path: String) -> LintConfig.PathKind {
  switch path {
  case "/p/Site": .folder
  case "/p/Gone.swift": .missing
  default: .file
  }
}

@Test(arguments: [
  (
    "--exclude Site/Big.swift=a measurement, kept\n\n--exclude Site/Old.swift=moved\n",
    ConfigRead.excluded(["/p/Site/Big.swift": "a measurement, kept", "/p/Site/Old.swift": "moved"])
  ),
  (
    "--example Kit/Card.swift\n",
    .refusal("/p/typedhtml-lint.txt:1: error: write --exclude <path>=<reason>")
  ),
  ("--counts\n", .refusal("/p/typedhtml-lint.txt:1: error: write --exclude <path>=<reason>")),
  (
    "\n--exclude Site/Big.swift\n",
    .refusal(
      "/p/typedhtml-lint.txt:2: error: --exclude takes <path>=<reason>: say why the file is left out"
    )
  ),
  (
    "--exclude Site/Big.swift=kept\n--exclude Gone.swift=moved\n",
    .refusal("/p/typedhtml-lint.txt:2: error: --exclude Gone.swift: no such file")
  ),
  (
    "--exclude Site=generated\n",
    .refusal("/p/typedhtml-lint.txt:1: error: --exclude Site is a folder; name each file")
  ),
])
func aConfigFileIsReadOrRefusedAtItsLine(text: String, want: ConfigRead) {
  do {
    let config = try LintConfig(text, file: "/p/typedhtml-lint.txt", kind: pathKind)
    #expect(want == .excluded(config.excluded))
  } catch {
    #expect(want == .refusal(error.description))
  }
}

/// A run by hand in the package's folder, `--manifest Package.swift`, scans paths with no folder before them.
@Test func aConfigInTheCurrentFolderExcludesThePathAsTheRunScansIt() throws {
  let config = try LintConfig(
    "--exclude Sources/Site/Measured.swift=a fixture",
    file: configPath(manifest: "Package.swift"), kind: { _ in .file })
  #expect(config.excluded == ["Sources/Site/Measured.swift": "a fixture"])
}

enum ConfigRead: Equatable, Sendable {
  case excluded([String: String])
  case refusal(String)
}

private func brs(_ count: Int) -> String {
  Array(repeating: "Br()", count: count).joined(separator: ", ")
}

private let big = "func page() -> P {\n  P(children: [\(brs(100))])\n}\n"

@Test func anExcludedFileIsLeftOutWithItsReasonAndOneTheRunDoesNotScanPasses() throws {
  let config = try LintConfig(
    "--exclude Big.swift=a fixture\n--exclude Other.swift=another target's", file: "/p/t.txt",
    kind: { _ in .file })
  let files = [
    (path: "/p/Big.swift", text: big),
    (path: "/p/Card.swift", text: "struct Card: FlowPart {\n  init() {}\n}\n"),
  ]
  let refused = lint(
    files, try LintArguments(["."]), partSources: [], config: .empty, manifest: nil)
  #expect(
    refused.findings == [
      "/p/Big.swift:1: error: page builds 101 elements in one body (limit 100): split it into parts, each its own function (see /p/Card.swift:1)"
    ])
  let excluded = lint(
    files, try LintArguments(["--counts", "."]), partSources: [], config: config, manifest: nil)
  #expect(excluded.findings == [])
  #expect(
    excluded.output == [
      "typedhtml-lint: 1 files, largest body none, limit 100; 1 excluded (/p/Big.swift: a fixture)"
    ])
}

@Test func aRefusalNamesTheFirstPartItFinds() throws {
  let page = (path: "/p/Site/Page.swift", text: big)
  let zeta = (path: "/p/Site/Zeta.swift", text: "struct Zeta: FlowPart {\n  init() {}\n}\n")
  let alpha = (
    path: "/p/Site/Alpha.swift", text: "import TypedHTML\n\nstruct Alpha: PhrasingPart {}\n"
  )
  let card = (path: "/p/Kit/Card.swift", text: "public struct Card: FlowPart {}\n")
  func see(_ files: [(path: String, text: String)], partsFrom: [(path: String, text: String)])
    throws -> [String]
  {
    lint(files, try LintArguments(["."]), partSources: partsFrom, config: .empty, manifest: nil)
      .findings
  }
  let over =
    "/p/Site/Page.swift:1: error: page builds 101 elements in one body (limit 100): split it into parts, each its own function"
  // The scanned files by path, before the modules depended on.
  #expect(
    try see([page, zeta, alpha], partsFrom: [card]) == [over + " (see /p/Site/Alpha.swift:3)"])
  #expect(try see([page], partsFrom: [card]) == [over + " (see /p/Kit/Card.swift:1)"])
  #expect(try see([page], partsFrom: []) == [over])
}

@Test func aPartOfAModuleDependedOnCountsWhereItIsCalled() throws {
  let page =
    "func page() -> Div {\n  Div(children: ["
    + Array(repeating: "Card()", count: 100).joined(separator: ", ") + "])\n}\n"
  let files = [(path: "Page.swift", text: page)]
  #expect(
    lint(files, try LintArguments(["."]), partSources: [], config: .empty, manifest: nil).findings
      == [])
  let card = (
    path: "Kit/Card.swift", text: "public struct Card: FlowPart {\n  public init() {}\n}\n"
  )
  #expect(
    lint(files, try LintArguments(["."]), partSources: [card], config: .empty, manifest: nil)
      .findings == [
        "Page.swift:1: error: page builds 101 elements in one body (limit 100): split it into parts, each its own function (see Kit/Card.swift:1)"
      ])
}

/// A consumer's run: the plugin always gives a target.
private func consumerLint(_ source: String, target: Bool = true) throws -> [String] {
  let arguments =
    target ? ["--manifest", "/p/Package.swift", "--target", "Site", "."] : ["."]
  return lint(
    [(path: "Page.swift", text: source)], try LintArguments(arguments), partSources: [],
    config: .empty, manifest: nil
  ).findings
}

private func node(_ name: String, _ conformance: String) -> String {
  "\(name) conforms to \(conformance), whose content check() cannot see: conform to FlowPart (or PhrasingPart) and give its content"
}

@Test(arguments: [
  (
    "struct Badge: Phrasing {\n  func render(into writer: inout HTMLWriter) {}\n}", 1,
    node("Badge", "Phrasing")
  ),
  ("import TypedHTML\n\nextension Icon: Flow {}", 3, node("Icon", "Flow")),
  ("public struct Title: Sendable, TypedHTML.Heading {}", 1, node("Title", "Heading")),
  ("enum Meta: Metadata {}", 1, node("Meta", "Metadata")),
  ("struct Box<T>: Node {}", 1, node("Box", "Node")),
  ("final class Mixed: PhrasingOrHeading {}", 1, node("Mixed", "PhrasingOrHeading")),
  ("extension Kit.Badge: Flow {}", 1, node("Kit.Badge", "Flow")),
])
func aNodeOfTheSitesOwnIsRefusedAtItsDeclaration(source: String, line: Int, want: String) throws {
  #expect(try consumerLint(source) == ["Page.swift:\(line): error: \(want)"])
}

@Test(arguments: [
  "struct Card: FlowPart {\n  var content: [any Flow] { [] }\n}",
  "struct List<Item: Flow>: FlowPart {}",
  "extension Box: PhrasingPart where T: Phrasing {}",
  "func page() -> some Flow {\n  Div()\n}",
  "struct Other: Elsewhere.Flow {}",
  "final class Kit {\n  class func make() -> any Flow { Div() }\n}",
])
func aPartOrAConstraintIsNoNodeOfTheSitesOwn(source: String) throws {
  #expect(try consumerLint(source) == [])
}

@Test(arguments: [
  (
    "Div(id: \"\", children: [])",
    #"ID "": an id is one token, not empty and without whitespace; write it as one word such as "email-field""#
  ),
  (
    "Div(id: \"main nav\")",
    #"ID "main nav": an id is one token, not empty and without whitespace; write it as one word such as "email-field""#
  ),
  (
    "Div(class: [\"card\", \"wide card\"])",
    #"Class "wide card": a Class is one class name; write each as its own value, as in ["card", "wide"]"#
  ),
  (
    "Div(class: [\"\"])",
    #"Class "": a Class is one class name; write each as its own value, as in ["card", "wide"]"#
  ),
  (
    "Div(attributes: [Attribute(name: \"aria-label\", value: \"x\")])",
    "Div's attributes give aria-label: pass it as role: or aria: ARIA(…)"
  ),
  (
    "Path(attributes: [Attribute(name: \"role\", value: \"img\")])",
    "Path's attributes give role, but ARIA in HTML allows Path no role or aria-* attribute"
  ),
  (
    "Div(attributes: [Attribute(name: \"hx-get\", value: \"/x\")])",
    "Div's attributes give hx-get: pass it as hx: Hx(…)"
  ),
  (
    "Button(attributes: [Attribute(name: \"onclick\", value: \"go()\")])",
    "Button's attributes give onclick, an event handler, which runs inline script: use htmx (hx:) or a Script file"
  ),
  (
    "Div(attributes: [Attribute(name: \"data-plan\", value: \"pro\")])",
    "Div's attributes give data-plan: pass it as dataset: [DataAttribute(name:value:)]"
  ),
  (
    "A(attributes: [Attribute(name: \"href\", value: \"/\")])",
    "A's attributes give href, which TypedHTML decides for A: pass it as href:"
  ),
  (
    "Div(attributes: [Attribute(name: \"title\", value: \"x\")])",
    "Div's attributes give title, which TypedHTML decides for Div: pass it as title:"
  ),
  (
    "SVG(attributes: [Attribute(name: \"viewbox\", value: \"0 0 1 1\")])",
    "SVG's attributes give viewbox, which the HTML parser reads as SVG's viewBox: pass it as viewBox:"
  ),
  (
    "TypedHTML.Div(attributes: [TypedHTML.Attribute(name: \"hx-post\", value: \"/x\")])",
    "Div's attributes give hx-post: pass it as hx: Hx(…)"
  ),
  (
    "[Attribute(name: \"hx-post\", value: \"/x\")]",
    "an element's attributes give hx-post: pass it as hx: Hx(…)"
  ),
  (
    "Card(attributes: [Attribute(name: \"class\", value: \"x\")])",
    "an element's attributes give class, which TypedHTML decides for every element: pass it as class:"
  ),
  (
    "Attribute(name: \"x y\", value: nil)",
    #"Attribute name "x y": a name holds no space, quote, ">", "/" or "="; write it as the parser reads it"#
  ),
  (
    "Attribute(name: \"pathLength\", value: \"1\")",
    #"Attribute name "pathLength": the HTML parser lowers a name (and gives SVG's its capitals back): write it as "pathlength""#
  ),
  (
    "DataAttribute(name: \"data-plan\", value: \"pro\")",
    #"DataAttribute name "data-plan": give the part after data-, in lowercase ASCII letters, digits, "-", "_" or ".""#
  ),
])
func aLiteralTheRenderWouldTrapOnIsRefused(expression: String, want: String) throws {
  let source = "func page() {\n  _ = \(expression)\n}\n"
  #expect(try consumerLint(source) == ["Page.swift:2: error: " + want])
}

@Test(arguments: [
  "Div(id: \"\\(prefix)-x\")",
  "Div(id: \"a\" + suffix)",
  "Div(class: [\"a\\tb\"])",
  "Card(id: \"\")",
  "Div(attributes: [Attribute(name: \"hx-swap-oob\", value: \"true\"), Attribute(name: \"x-cloak\", value: nil)])",
  "Path(attributes: [Attribute(name: \"tabindex\", value: \"0\")])",
  "DataAttribute(name: \"plan\", value: \"pro\")",
  "Div(id: \"jobs\", class: [\"card\", \"wide\"])",
])
func aLiteralTheRenderTakesOrTheRuleCannotReadPasses(expression: String) throws {
  #expect(try consumerLint("func page() {\n  _ = \(expression)\n}\n") == [])
}

/// TypedHTML's own sources and tests declare nodes and write trapping literals on purpose, and the gate's run of them
/// gives no target.
@Test func theConsumerRulesApplyOnlyInARunGivenATarget() throws {
  let source =
    "private struct Badge: Phrasing {}\nlet a = Div(attributes: [Attribute(name: \"aria-label\", value: \"x\")])\n"
  #expect(try consumerLint(source, target: false) == [])
  #expect(try consumerLint(source).count == 2)
}

/// Each literal refusal's fixed words are the library's trap's, so the build says what the first render would.
@Test func theLiteralRefusalsUseTheLibrarysTrapWords() throws {
  let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    .deletingLastPathComponent().appending(path: "Sources/TypedHTML")
  let library = try ["Attributes.swift", "Values.swift"].map {
    try String(contentsOf: root.appending(path: $0), encoding: .utf8)
  }.joined()
  for words in [
    "an id is one token, not empty and without whitespace; write it as one word such as",
    "a Class is one class name; write each as its own value, as in",
    "a name holds no space, quote,",
    "the HTML parser lowers a name (and gives SVG's its capitals back): write it as",
    "give the part after data-, in lowercase ASCII letters, digits,",
    "which the HTML parser reads as SVG's",
    "which TypedHTML decides for",
    "pass it as role: or aria: ARIA(…)", "no role or aria-* attribute", "pass it as hx: Hx(…)",
    "pass it as dataset: [DataAttribute(name:value:)]",
    "an event handler, which runs inline script: use htmx (hx:) or a Script file",
  ] {
    #expect(library.contains(words), "\(words)")
  }
}
