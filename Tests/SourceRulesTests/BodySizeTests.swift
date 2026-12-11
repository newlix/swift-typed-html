import Foundation
import SourceRules
import Testing

// Decision 40.

private func sizes(_ source: String, parts: Bool = true) -> [String] {
  let tokens = lex(source)
  let builders = elementTypeNames.union(parts ? partTypeNames(in: tokens) : [])
  return bodySizes(tokens, builders: builders).map { "\($0.line): \($0.name): \($0.elements)" }
}

@Test func aClosureIsABodyOfItsOwn() {
  let source = """
    func table(rows: [String]) -> Table {
      Table(rows: .rows(rows.map { row in
        Tr(cells: [Td(children: [Text(row)]), Td(children: [])])
      }))
    }
    """
  #expect(sizes(source) == ["1: table: 1", "2: a closure in table: 3"])
}

@Test func aKeywordAsALabelIsALabel() {
  let source = """
    func icon(class: [Class] = [], rows: [ID]) -> SVG {
      _ = Label(for: rows[0], children: rows.map { _ in Br() })
      return SVG(class: `class`, children: [Path(d: "M0 0")])
    }
    """
  #expect(sizes(source) == ["1: icon: 3", "2: a closure in icon: 1"])
}

@Test func aBlockBelongsToTheBodyAroundIt() {
  let source = """
    func f(a: Int?, items: [Int]) -> [any Flow] {
      var out: [any Flow] = [Div(children: [])]
      if let a, a > 0 {
        out.append(P(children: []))
      } else if a == nil {
        out.append(Hr())
      }
      for item in items where item > 0 {
        switch item {
        case 1: out.append(Br())
        default: break
        }
      }
      guard let first = items.first(where: { $0 > 1 }) else { return out }
      do { out.append(Span(children: [])) } catch {}
      return out + [Em(children: [])]
    }
    """
  #expect(sizes(source) == ["1: f: 6", "14: a closure in f: 0"])
}

@Test func eachDeclarationIsItsBody() {
  let source = """
    let banner = Div(children: [P(children: [])])
    struct Page {
      let id: ID
      static let rule = Hr()
      var body: Main {
        get { Main(children: [Div(children: [])]) }
      }
      var title: Text { Text("x") }
      init(id: ID) {
        self.id = id
        _ = Span(children: [])
      }
      func render() -> String {
        Div(children: []).render()
      }
    }
    """
  #expect(
    sizes(source) == [
      "1: banner: 2", "4: rule: 1", "5: body: 2", "8: title: 0", "9: init: 1", "13: render: 1",
    ])
}

@Test func aPartIsCountedWhereItIsCalled() {
  let source = """
    struct Card: FlowPart {
      let content: [any Flow]
      init(title: String) {
        content = [Article(children: [H2(children: [Text(title)])])]
      }
    }
    extension Badge: PhrasingPart {}
    func page() -> Main {
      Main(children: [Card(title: "a"), Card(title: "b"), P(children: [Badge()])])
    }
    """
  #expect(sizes(source) == ["3: init: 2", "8: page: 5"])
  #expect(sizes(source, parts: false) == ["3: init: 2", "8: page: 2"])
}

@Test func onlyAnInitCallCounts() {
  let source = """
    func f(kit: Kit) -> Div {
      let a = TypedHTML.Div(children: [])
      let b = kit.Div(children: [])
      let c: [Div] = [], d = Div.self
      // Div(children: [])
      let e = "Div(children: [])"
      return Div(children: [a])
    }
    """
  #expect(sizes(source) == ["1: f: 2"])
  #expect(sizes("extension Kit {\n  func Div(children: [Int]) -> Int { 0 }\n}") == ["2: Div: 0"])
}

@Test func aBodyOverTheLimitIsRefusedNamingItsFix() {
  let calls = Array(repeating: "Br()", count: 101).joined(separator: ", ")
  let source =
    "func short() -> P { P(children: []) }\nfunc page() -> P {\n  P(children: [\(calls)])\n}\n"
  #expect(
    bodySizeFindings(lex(source), builders: elementTypeNames) == [
      "2: page builds 102 elements in one body (limit 100): split it into parts, each its own function"
    ])
  #expect(bodySizeFindings(lex(source), builders: elementTypeNames, limit: 102) == [])
}

private func brs(_ count: Int) -> String {
  Array(repeating: "Br()", count: count).joined(separator: ", ")
}

@Test func readmesSizeLineIsWhatTheToolWrites() throws {
  let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    .deletingLastPathComponent().path
  let readme = try String(contentsOfFile: root + "/README.md", encoding: .utf8)
  let source =
    String(repeating: "\n", count: 11) + """
      func jobsPage() -> Main {
        Main(children: [
          Header(children: [\(brs(20))]),
          Section(class: ["job-list"], children: [\(brs(87))]),
          Footer(children: [\(brs(30))]),
        ])
      }
      """
  let lines = try lint(
    [(path: "/work/site/Sources/Site/Jobs.swift", text: source)], LintArguments(["."]),
    partSources: [], config: .empty, manifest: nil
  ).findings
  #expect(
    lines == [
      "/work/site/Sources/Site/Jobs.swift:12: error: jobsPage builds 141 elements in one body (limit 100): move the Section at line 15 (88 elements, class \"job-list\") into a part, e.g. JobList"
    ])
  #expect(readme.contains("```\n" + lines.joined(separator: "\n") + "\n```"))
}

@Test func theCutIsTheSubtreeNearestTheTopThatBringsTheBodyWithinTheLimit() {
  let source = """
    func page() -> Main {
      Main(children: [
        Section(id: "jobs", children: [
          Ul(children: [\(brs(60))]),
        ]),
        Section(id: "saved-jobs", children: [Ul(class: ["job-list"], children: [\(brs(43))])]),
      ])
    }
    """
  // 108 elements: the second Section (45) leaves 64; the first (62) is as near the top but larger; the Ul (61) is
  // deeper. A class inside names a kind, where the Section's own id names one.
  #expect(
    bodySizeFindings(lex(source), builders: elementTypeNames) == [
      "1: page builds 108 elements in one body (limit 100): move the Section at line 6 (45 elements, class \"job-list\") into a part, e.g. JobList"
    ])
}

@Test func whenNoCutIsEnoughTheLargestIsNamed() {
  let source = """
    func page() -> Table {
      Table(
        caption: Caption(children: [\(brs(30))]),
        children: [
          Div(children: [\(brs(4))]),
          Div(children: [\(brs(9))]),
        ],
        other: [\(brs(70))])
    }
    """
  // 117 elements: the second Div (10) leaves 108; the Caption (31) would leave 87, but a typed field takes no part.
  #expect(
    bodySizeFindings(lex(source), builders: elementTypeNames) == [
      "1: page builds 117 elements in one body (limit 100): move the Div at line 6 (10 elements) into a part"
    ])
}

@Test func aCutIsAChildrenElementNotATypedField() {
  let source = """
    func list() -> Ul {
      Ul(items: [
        Li(children: [Div(id: "open-jobs", children: [\(brs(60))])]),
        Li(children: [\(brs(45))]),
      ])
    }
    """
  // 109 elements: each Li is nearer the top, but items: takes an Li, not a part. With no class, the id names it.
  #expect(
    bodySizeFindings(lex(source), builders: elementTypeNames) == [
      "1: list builds 109 elements in one body (limit 100): move the Div at line 3 (61 elements, id \"open-jobs\") into a part, e.g. OpenJobs"
    ])
}

@Test func aSuggestedNameIsNoElementsName() {
  let source = """
    func page() -> Body {
      Body(children: [Div(class: ["header"], children: [\(brs(60))]), \(brs(45))])
    }
    """
  #expect(
    bodySizeFindings(lex(source), builders: elementTypeNames) == [
      "1: page builds 107 elements in one body (limit 100): move the Div at line 2 (61 elements, class \"header\") into a part, e.g. HeaderPart"
    ])
}

@Test func aBodyOfSingleElementsHasNoCut() {
  let source = "func page() -> P {\n  P(children: [\(brs(101))])\n}\n"
  #expect(
    bodySizeFindings(lex(source), builders: elementTypeNames, example: "Sources/Site/Card.swift")
      == [
        "1: page builds 102 elements in one body (limit 100): split it into parts, each its own function (see Sources/Site/Card.swift)"
      ])
}

@Test func siblingsOfOneShapeAreNamed() {
  let source = """
    func nav() -> Ul {
      Ul(children: [
        Li(children: [A(href: "/a", children: ["A"])]),
        Li(children: [A(href: "/b", children: ["B"])]),
        Li(children: [A(href: "/c", children: ["C"])]),
        Li(children: [Strong(children: ["D"])]),
      ])
    }
    """
  #expect(
    repeatedShapeFindings(
      lex(source), builders: elementTypeNames, example: "Sources/Site/Nav.swift")
      == [
        "3: 3 siblings at lines 3–5 have one shape (Li(A)): write one part and map an array of their values (see Sources/Site/Nav.swift)"
      ])
}

@Test(arguments: [
  // Two of one shape.
  "Ul(children: [Li(children: [A(href: \"/a\")]), Li(children: [A(href: \"/b\")])])",
  // Single elements differ in their text alone.
  "Tr(cells: [Td(children: [\"a\"]), Td(children: [\"b\"]), Td(children: [\"c\"])])",
  // Not side by side: another shape between them.
  "Div(children: [P(children: [Em()]), P(children: [Em()]), Hr(), P(children: [Em()])])",
  // Each in a list of its own.
  "Div(children: [P(children: [Em()])]); _ = Div(children: [P(children: [Em()])]); _ = Div(children: [P(children: [Em()])])",
  // Mapped already: one call in a closure.
  "Ul(children: items.map { Li(children: [A(href: $0)]) })",
])
func aRepeatedShapeNeedsThreeSiblingsOfTwoElementsSideBySide(body: String) {
  let source = "func f() {\n  _ = \(body)\n}\n"
  #expect(repeatedShapeFindings(lex(source), builders: elementTypeNames) == [])
}

@Test(arguments: [
  (["Sources"], nil),
  (["--counts", "--exclude", "Tests/Big.swift=a measurement", "Sources", "Tests"], nil),
  (
    ["--exclude", "Tests/Big.swift", "Sources"],
    "--exclude takes <path>=<reason>: say why the file is left out"
  ),
  (
    ["--exclude", "Tests/Big.swift= ", "Sources"],
    "--exclude takes <path>=<reason>: say why the file is left out"
  ),
  (["--limit", "200", "Sources"], "unknown option --limit"),
  (["--example", "Sources/Site/Card.swift", "Sources"], nil),
  (["Sources", "--example"], "--example takes the path of a file that shows a part"),
  (["--parts-from", "Sources/Kit", "Tests"], nil),
  (["Tests", "--parts-from"], "--parts-from takes the path of a file or folder whose parts count"),
  (["--config", "typedhtml-lint.txt", "Sources"], nil),
  (["Sources", "--config"], "--config takes the path of a typedhtml-lint.txt"),
  (
    ["--counts"],
    "usage: typedhtml-lint [--counts] [--example <path>] [--exclude <path>=<reason>]... [--parts-from <path>]... [--config <path>] [--manifest <path> --target <name>] <path>..."
  ),
])
func theToolsArgumentsAreReadOrRefused(arguments: [String], refusal: String?) {
  do {
    _ = try LintArguments(arguments)
    #expect(refusal == nil)
  } catch {
    #expect(error.description == refusal)
  }
}

@Test func theToolLeavesOutAnExcludedFileWithItsReasonOnly() throws {
  let big =
    "func page() -> P {\n  P(children: ["
    + Array(repeating: "Br()", count: 100).joined(separator: ", ") + "])\n}\n"
  let files = [
    (path: "Big.swift", text: big),
    (path: "Card.swift", text: "struct Card: FlowPart {\n  init() {}\n}\n"),
  ]
  let refused = try lint(
    files, LintArguments(["."]), partSources: [], config: .empty, manifest: nil)
  #expect(
    refused.findings == [
      "Big.swift:1: error: page builds 101 elements in one body (limit 100): split it into parts, each its own function"
    ])
  #expect(refused.output == [])
  let excluded = try lint(
    files, LintArguments(["--counts", "--exclude", "Big.swift=a fixture", "."]), partSources: [],
    config: .empty, manifest: nil)
  #expect(excluded.findings == [])
  #expect(
    excluded.output == [
      "typedhtml-lint: 1 files, largest body none, limit 100; 1 excluded (Big.swift: a fixture)"
    ])
  #expect(
    throws: LintUsageError(
      description: "--exclude Gone.swift: no file scanned has that path; remove it")
  ) {
    try lint(
      files, LintArguments(["--exclude", "Gone.swift=moved", "."]), partSources: [], config: .empty,
      manifest: nil)
  }
}

@Test func theToolRefusesARepeatedShapeNamingTheExample() throws {
  let nav = """
    func nav() -> Ul {
      Ul(children: [
        Li(children: [A(href: "/a")]), Li(children: [A(href: "/b")]), Li(children: [A(href: "/c")]),
      ])
    }
    """
  let result = try lint(
    [(path: "Nav.swift", text: nav)], LintArguments(["--example", "Examples/Card.swift", "."]),
    partSources: [], config: .empty, manifest: nil)
  #expect(
    result.findings == [
      "Nav.swift:3: error: 3 siblings at line 3 have one shape (Li(A)): write one part and map an array of their values (see Examples/Card.swift)"
    ])
}

@Test func aPartOfAModuleDependedOnCountsWhereItIsCalled() throws {
  let page =
    "func page() -> Div {\n  Div(children: ["
    + Array(repeating: "Card()", count: 100).joined(separator: ", ") + "])\n}\n"
  let files = [(path: "Page.swift", text: page)]
  #expect(
    try lint(files, LintArguments(["."]), partSources: [], config: .empty, manifest: nil).findings
      == [])
  let card = "public struct Card: FlowPart {\n  public init() {}\n}\n"
  #expect(
    try lint(files, LintArguments(["."]), partSources: [card], config: .empty, manifest: nil)
      .findings == [
        "Page.swift:1: error: page builds 101 elements in one body (limit 100): split it into parts, each its own function"
      ])
}

@Test(arguments: [
  (
    "--example Kit/Card.swift\n\n--exclude Site/Big.swift=a measurement, kept\n",
    ConfigRead.options(
      example: "/p/Kit/Card.swift", excluded: ["/p/Site/Big.swift": "a measurement, kept"])
  ),
  (
    "--counts\n",
    .refusal("/p/typedhtml-lint.txt:1: write --example <path> or --exclude <path>=<reason>")
  ),
  (
    "\n--exclude Site/Big.swift\n",
    .refusal(
      "/p/typedhtml-lint.txt:2: --exclude takes <path>=<reason>: say why the file is left out")
  ),
  (
    "--example A.swift\n--example B.swift\n",
    .refusal("/p/typedhtml-lint.txt:2: a second --example; keep one")
  ),
  ("--limit 200\n", .refusal("/p/typedhtml-lint.txt:1: unknown option --limit")),
])
func aConfigFileIsReadOrRefused(text: String, want: ConfigRead) {
  do {
    let config = try LintConfig(text, file: "/p/typedhtml-lint.txt", root: "/p")
    #expect(want == .options(example: config.example, excluded: config.excluded))
  } catch {
    #expect(want == .refusal(error.description))
  }
}

@Test func aConfigExcludeLeavesOutAFileWhereScannedAndPassesElsewhere() throws {
  let big =
    "func page() -> P {\n  P(children: ["
    + Array(repeating: "Br()", count: 100).joined(separator: ", ") + "])\n}\n"
  let config = try LintConfig(
    "--exclude Site/Big.swift=a fixture\n--example Kit/Card.swift", file: "t.txt", root: "/p")
  let excluded = try lint(
    [(path: "/p/Site/Big.swift", text: big)], LintArguments(["."]), partSources: [],
    config: config, manifest: nil)
  #expect(excluded.findings == [])
  let elsewhere = try lint(
    [(path: "/p/Site/Other.swift", text: big)], LintArguments(["."]), partSources: [],
    config: config, manifest: nil)
  #expect(
    elsewhere.findings == [
      "/p/Site/Other.swift:1: error: page builds 101 elements in one body (limit 100): split it into parts, each its own function (see /p/Kit/Card.swift)"
    ])
  #expect(
    throws: LintUsageError(description: "--example is in the config too; give it in one place")
  ) {
    try lint(
      [(path: "/p/Site/Other.swift", text: big)], LintArguments(["--example", "A.swift", "."]),
      partSources: [], config: config, manifest: nil)
  }
}

enum ConfigRead: Equatable, Sendable {
  case options(example: String?, excluded: [String: String])
  case refusal(String)
}
