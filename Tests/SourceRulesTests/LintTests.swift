import AttributeRules
import Foundation
import SourceRules
import Testing
import TypedHTML

// Decision 40: the tool's command line, its config, the part it names, and the rules over a consumer's sources.

private let usageLine =
  "usage: typedhtml-lint [--counts] [--parts-from <path>]... [--manifest <path> --target <name>] <path>..."

@Test(arguments: [
  (["Sources"], nil),
  (["--counts", "Sources", "Tests"], nil),
  (["--parts-from", "Sources/Kit", "Tests"], nil),
  (
    ["Tests", "--parts-from"],
    "typedhtml-lint: --parts-from takes the path of a file or folder whose parts and type names count"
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

@Test func theToolsArgumentsAreReadIntoTheRunsValues() throws {
  let plain = try LintArguments(["Sources", "Tests"])
  #expect(plain.paths == ["Sources", "Tests"])
  #expect(!plain.printsCounts)
  #expect(plain.partsFrom == [])
  #expect(plain.target == nil)
  let plugin = try LintArguments([
    "--counts", "--manifest", "/p/Package.swift", "--parts-from", "/p/Kit", "--target", "Site",
    "--parts-from", "/p/Util", "/p/Site",
  ])
  #expect(plugin.paths == ["/p/Site"])
  #expect(plugin.printsCounts)
  #expect(plugin.partsFrom == ["/p/Kit", "/p/Util"])
  #expect(plugin.target?.name == "Site")
  #expect(plugin.target?.manifestPath == "/p/Package.swift")
}

/// The options a run takes from typedhtml-lint.txt alone, --help and a mistyped one are named, with the usage below.
@Test(arguments: ["--example", "--exclude", "--config", "--help", "--limit"])
func anUnknownOptionIsNamedWithTheUsage(option: String) {
  let error = #expect(throws: LintUsageError.self) { try LintArguments([option, "x", "Sources"]) }
  #expect(error?.description == "typedhtml-lint: unknown option \(option)\n" + usageLine)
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
    let config = try LintConfig(text, file: "/p/typedhtml-lint.txt", pathKind: pathKind)
    #expect(want == .excluded(config.excluded))
  } catch {
    #expect(want == .refusal(error.description))
  }
}

/// A run by hand in the package's folder, `--manifest Package.swift`, scans paths with no folder before them.
@Test func aConfigInTheCurrentFolderExcludesThePathAsTheRunScansIt() throws {
  let config = try LintConfig(
    "--exclude Sources/Site/Measured.swift=a fixture",
    file: configPath(manifest: "Package.swift"), pathKind: { _ in .file })
  #expect(config.excluded == ["Sources/Site/Measured.swift": "a fixture"])
}

enum ConfigRead: Equatable, Sendable {
  case excluded([String: String])
  case refusal(String)
}

/// The plugin's run of target Site, whose manifest builds it with warnings as errors.
private func site(config: LintConfig = .empty) -> LintTarget {
  let manifest =
    "let package = Package(name: \"site\", targets: [.target(name: \"Site\", swiftSettings: [.treatAllWarnings(as: .error)])])\n"
  return LintTarget(
    name: "Site", manifest: (path: "/p/Package.swift", text: manifest), config: config)
}

private func brs(_ count: Int) -> String {
  Array(repeating: "Br()", count: count).joined(separator: ", ")
}

private let big = "func page() -> P {\n  P(children: [\(brs(100))])\n}\n"

@Test func anExcludedFileIsLeftOutWithItsReasonAndOneTheRunDoesNotScanPasses() throws {
  let config = try LintConfig(
    "--exclude Big.swift=a fixture\n--exclude Other.swift=another target's", file: "/p/t.txt",
    pathKind: { _ in .file })
  let files = [
    (path: "/p/Big.swift", text: big),
    (path: "/p/Card.swift", text: "struct Card: FlowPart {\n  init() {}\n}\n"),
  ]
  let refused = lint(files, partSources: [], printsCounts: false, target: nil)
  #expect(
    refused.findings == [
      "/p/Big.swift:1: error: page builds 101 elements in one body (limit 100): split it into parts, each its own function (see /p/Card.swift:1)"
    ])
  let excluded = lint(files, partSources: [], printsCounts: true, target: site(config: config))
  #expect(excluded.findings == [])
  #expect(
    excluded.output == [
      "typedhtml-lint: 1 files, largest body none, limit 100; 1 excluded (/p/Big.swift: a fixture); target Site builds with warnings as errors"
    ])
}

/// A config beside `--manifest ./Package.swift`, or a line written `./…`, names the file a run of `Sources` or `.`
/// scans: both sides are compared with `.`, `..` and repeated `/` resolved.
@Test(arguments: ["Sources/Site/Big.swift", "./Sources/Site/Big.swift"])
func anExcludedPathMatchesHoweverEitherSideSpellsIt(scanned: String) throws {
  let config = try LintConfig(
    "--exclude ./Sources//Kit/../Site/Big.swift=a fixture",
    file: configPath(manifest: "./Package.swift"), pathKind: { _ in .file })
  let result = lint(
    [(path: scanned, text: big)], partSources: [], printsCounts: false,
    target: site(config: config))
  #expect(result.findings == [])
  #expect(
    result.output == [
      "typedhtml-lint: 0 files, largest body none, limit 100; 1 excluded (\(scanned): a fixture); target Site builds with warnings as errors"
    ])
}

@Test func theSummarySaysWhetherTheConsumerRulesRan() {
  let file = [(path: "Page.swift", text: "func page() {}\n")]
  #expect(
    lint(file, partSources: [], printsCounts: false, target: nil).output == [
      "typedhtml-lint: 1 files, largest body none, limit 100; consumer rules off: no --target"
    ])
  #expect(
    lint(file, partSources: [], printsCounts: false, target: site()).output == [
      "typedhtml-lint: 1 files, largest body none, limit 100; target Site builds with warnings as errors"
    ])
}

@Test func aRefusalNamesTheFirstPartItFinds() {
  let page = (path: "/p/Site/Page.swift", text: big)
  let zeta = (path: "/p/Site/Zeta.swift", text: "struct Zeta: FlowPart {\n  init() {}\n}\n")
  let alpha = (
    path: "/p/Site/Alpha.swift", text: "import TypedHTML\n\nstruct Alpha: PhrasingPart {}\n"
  )
  let card = (path: "/p/Kit/Card.swift", text: "public struct Card: FlowPart {}\n")
  func see(_ files: [(path: String, text: String)], partsFrom: [(path: String, text: String)])
    -> [String]
  {
    lint(files, partSources: partsFrom, printsCounts: false, target: nil).findings
  }
  let over =
    "/p/Site/Page.swift:1: error: page builds 101 elements in one body (limit 100): split it into parts, each its own function"
  // The scanned files by path, before the modules depended on.
  #expect(
    see([page, zeta, alpha], partsFrom: [card]) == [over + " (see /p/Site/Alpha.swift:3)"])
  #expect(see([page], partsFrom: [card]) == [over + " (see /p/Kit/Card.swift:1)"])
  #expect(see([page], partsFrom: []) == [over])
}

@Test func aPartOfAModuleDependedOnCountsWhereItIsCalled() {
  let page =
    "func page() -> Div {\n  Div(children: ["
    + Array(repeating: "Card()", count: 100).joined(separator: ", ") + "])\n}\n"
  let files = [(path: "Page.swift", text: page)]
  #expect(lint(files, partSources: [], printsCounts: false, target: nil).findings == [])
  let card = (
    path: "Kit/Card.swift", text: "public struct Card: FlowPart {\n  public init() {}\n}\n"
  )
  #expect(
    lint(files, partSources: [card], printsCounts: false, target: nil).findings == [
      "Page.swift:1: error: page builds 101 elements in one body (limit 100): split it into parts, each its own function (see Kit/Card.swift:1)"
    ])
}

/// A consumer's run: the plugin always gives a target. `kit` is a module it depends on (`--parts-from`).
private func consumerLint(_ source: String, target: Bool = true, kit: String? = nil) -> [String] {
  lint(
    [(path: "Page.swift", text: source)],
    partSources: kit.map { [(path: "Kit/Kit.swift", text: $0)] } ?? [], printsCounts: false,
    target: target ? site() : nil
  ).findings
}

private let partFix = "conform to FlowPart (or PhrasingPart) and give its content"

private func node(
  _ name: String, _ conformance: String, verb: String = "conforms to", fix: String = partFix
)
  -> String
{
  "\(name) \(verb) \(conformance), whose content check() cannot see: \(fix)"
}

@Test(arguments: [
  (
    "struct Badge: Phrasing {\n  func render(into writer: inout HTMLWriter) {}\n}", 1,
    node("Badge", "Phrasing")
  ),
  ("import TypedHTML\n\nextension Icon: Flow {}", 3, node("Icon", "Flow")),
  (
    "public struct Title: Sendable, TypedHTML.Heading {}", 1,
    node(
      "Title", "Heading",
      fix:
        "write a function that returns the H1…H6 element, its children a PhrasingPart if they repeat"
    )
  ),
  (
    "enum Meta: Metadata {}", 1,
    node(
      "Meta", "Metadata",
      fix:
        "build its elements in a function returning [any Metadata] and give them to Head(children:)"
    )
  ),
  ("struct Box<T>: Node {}", 1, node("Box", "Node")),
  ("final class Mixed: PhrasingOrHeading {}", 1, node("Mixed", "PhrasingOrHeading")),
  ("extension Kit.Badge: Flow {}", 1, node("Kit.Badge", "Flow")),
  (
    "struct Cell: TableCell {}", 1,
    node(
      "Cell", "TableCell",
      fix: "write a function that returns the Td or Th, and give it to Tr(cells:)")
  ),
  (
    "enum Choice: SelectOption {}", 1,
    node(
      "Choice", "SelectOption",
      fix:
        "write a function that returns the Option, Optgroup or Hr, and give it to Select(options:)")
  ),
  (
    "struct Icon: SVGContent {}", 1,
    node(
      "Icon", "SVGContent",
      fix:
        "write a function that returns the shapes, and give them to SVG(children:) or G(children:)")
  ),
  ("protocol Tile: Flow {}\nstruct Card: Tile {}", 1, node("Tile", "Flow", verb: "refines")),
])
func aNodeOfTheSitesOwnIsRefusedAtItsDeclaration(source: String, line: Int, want: String) throws {
  #expect(consumerLint(source) == ["Page.swift:\(line): error: \(want)"])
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
  #expect(consumerLint(source) == [])
}

/// A protocol or type of the same name the site or a module it depends on declares is its own, not TypedHTML's;
/// written `TypedHTML.<name>`, it is TypedHTML's.
@Test(arguments: [
  ("protocol Node {}\nstruct Badge: Node {}", nil, [String]()),
  ("struct Badge: Node {}", "public protocol Node {}", []),
  (
    "protocol Node {}\nstruct Badge: TypedHTML.Node {}", nil,
    ["Page.swift:2: error: " + node("Badge", "Node")]
  ),
  (
    "struct Attribute {\n  init(name: String, value: String?) {}\n}\nlet a = Attribute(name: \"Color\", value: nil)",
    nil, []
  ),
  ("let a = DataAttribute(name: \"data-x\", value: \"y\")", "public struct DataAttribute {}", []),
  ("let d = Div(id: \"a b\")", "public struct Div {}", []),
  (
    "struct Attribute {}\nlet a = TypedHTML.Attribute(name: \"Color\", value: nil)", nil,
    [
      #"Page.swift:2: error: Attribute name "Color": the HTML parser lowers a name (and gives SVG's its capitals back): write it as "color""#
    ]
  ),
])
func aNameTheSiteDeclaresIsItsOwn(source: String, kit: String?, want: [String]) throws {
  #expect(consumerLint(source, kit: kit) == want)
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
    "Path's attributes give role, but Path takes no role or aria-* attribute"
  ),
  (
    "Meta(attributes: [Attribute(name: \"aria-label\", value: \"x\")])",
    "Meta's attributes give aria-label, but ARIA in HTML allows Meta no role or aria-* attribute"
  ),
  (
    "SVG(attributes: [Attribute(name: \"hx-get\", value: \"/x\")])",
    "SVG's attributes give hx-get, but SVG takes no htmx attributes"
  ),
  (
    "Meta(attributes: [Attribute(name: \"hx-get\", value: \"/x\")])",
    "Meta's attributes give hx-get, but Meta takes no htmx attributes"
  ),
  (
    "Path(attributes: [Attribute(name: \"onclick\", value: \"go()\")])",
    "Path's attributes give onclick, an event handler, which runs inline script: use a Script file"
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
  #expect(consumerLint(source) == ["Page.swift:2: error: " + want])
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
  #expect(consumerLint("func page() {\n  _ = \(expression)\n}\n") == [])
}

/// TypedHTML's own sources and tests declare nodes and write trapping literals on purpose, and the gate's run of them
/// gives no target.
@Test func theConsumerRulesApplyOnlyInARunGivenATarget() throws {
  let source =
    "private struct Badge: Phrasing {}\nlet a = Div(attributes: [Attribute(name: \"aria-label\", value: \"x\")])\n"
  #expect(consumerLint(source, target: false) == [])
  #expect(consumerLint(source).count == 2)
}

/// A protocol TypedHTML adds that refines `Node` needs its fix written before the lint refuses it.
@Test func eachNodeProtocolHasItsFix() {
  #expect(Set(nodeProtocolFixes.keys) == nodeProtocolNames)
}

/// The lint's refusal of a literal and the library's trap on it are one function's text (`AttributeRules`), so the
/// build says what the first render would.
@Test func aLiteralTheLintRefusesTrapsWithTheSameText() async throws {
  let source =
    "func page() {\n  _ = Button(attributes: [Attribute(name: \"hx-on:click\", value: \"go()\")], children: [])\n}\n"
  let found = consumerLint(source)
  #expect(
    found == [
      "Page.swift:2: error: Button's attributes give hx-on:click, an event handler, which runs inline script: use a Script file"
    ])
  let result = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) {
    _ = Button(attributes: [Attribute(name: "hx-on:click", value: "go()")], children: [])
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  let text = try #require(found.first?.split(separator: "error: ", maxSplits: 1).last)
  #expect(stderr.contains(String(text)), "stderr: \(stderr)")
}

/// The htmx names the library's trap and the lint refuse are the ones `Hx` writes, every field and verb set.
@Test func theRefusedHtmxNamesAreTheOnesHxWrites() {
  let full = Div(
    hx: Hx(
      request: .post("/save"), target: .closest("tr"), swap: HxSwap(.outerHTML),
      trigger: [HxTrigger(.submit)], select: "main", vals: ["a": "1"], confirm: "Sure?",
      indicator: [.find(".spinner")], pushURL: .false, boost: false, disabledElt: [.this],
      include: [.closest("form")], params: .noParams, headers: ["X": "y"],
      sync: HxSync(.closest("form"), strategy: .abort)),
    children: []
  ).render()
  let verbs = [HxRequest.get("/a"), .put("/a"), .patch("/a"), .delete("/a")].map {
    Div(hx: Hx(request: $0), children: []).render()
  }
  let written = ([full] + verbs).flatMap { html in
    html.split(separator: " ").compactMap { word in
      word.hasPrefix("hx-") ? word.split(separator: "=").first.map(String.init) : nil
    }
  }
  #expect(Set(written) == hxAttributeNames)
}
