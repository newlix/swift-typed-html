import Foundation
import SourceRules
import Testing

// Decision 40: each body's element and part inits, counted as the rule counts them.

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
  // Lucide's icon functions in swift-ciderui take `class:`; a label takes `for:`.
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

@Test func readmesSizeLineIsWhatTheToolWrites() throws {
  let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    .deletingLastPathComponent().path
  let readme = try String(contentsOfFile: root + "/README.md", encoding: .utf8)
  let calls = Array(repeating: "Br()", count: 139).joined(separator: ", ")
  let source =
    String(repeating: "\n", count: 11) + "func jobsPage() -> P {\n  P(children: [\(calls)])\n}\n"
  let lines = bodySizeFindings(lex(source), builders: elementTypeNames).map {
    "Sources/Site/Jobs.swift:\($0)"
  }
  #expect(
    lines == [
      "Sources/Site/Jobs.swift:12: jobsPage builds 140 elements in one body (limit 100): split it into parts, each its own function"
    ])
  #expect(readme.contains("```\n" + lines.joined(separator: "\n") + "\n```"))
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
  (["--counts"], "usage: typedhtml-lint [--counts] [--exclude <path>=<reason>]... <path>..."),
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
  let refused = try lint(files, LintArguments(["."]))
  #expect(
    refused.findings == [
      "Big.swift:1: page builds 101 elements in one body (limit 100): split it into parts, each its own function"
    ])
  #expect(refused.output == [])
  let excluded = try lint(
    files, LintArguments(["--counts", "--exclude", "Big.swift=a fixture", "."]))
  #expect(excluded.findings == [])
  #expect(excluded.output == ["typedhtml-lint: 1 files, largest body none, limit 100"])
  #expect(
    throws: LintUsageError(
      description: "--exclude Gone.swift: no file scanned has that path; remove it")
  ) {
    try lint(files, LintArguments(["--exclude", "Gone.swift=moved", "."]))
  }
}
