import Foundation
import SourceRules
import Testing

// Decision 40.

/// `--counts`' lines for `source` as `Page.swift`, the summary left out: each body building an element, largest
/// first.
private func sizes(_ source: String) -> [String] {
  lint([(path: "Page.swift", text: source)], partSources: [], printsCounts: true, target: nil)
    .output.filter { !$0.hasPrefix("typedhtml-lint: ") }
}

/// The refusals of `source` as `Page.swift`, beside `others`.
private func refusals(_ source: String, others: [(path: String, text: String)] = []) -> [String] {
  lint(
    [(path: "Page.swift", text: source)] + others, partSources: [], printsCounts: false,
    target: nil
  ).findings
}

@Test func aClosureIsABodyOfItsOwn() {
  let source = """
    func table(rows: [String]) -> Table {
      Table(rows: .rows(rows.map { row in
        Tr(cells: [Td(children: [Text(row)]), Td(children: [])])
      }))
    }
    """
  #expect(sizes(source) == ["Page.swift:2: a closure in table: 3", "Page.swift:1: table: 1"])
}

@Test func aKeywordAsALabelIsALabel() {
  let source = """
    func icon(class: [Class] = [], rows: [ID]) -> SVG {
      _ = Label(for: rows[0], children: rows.map { _ in Br() })
      return SVG(class: `class`, children: [Path(d: "M0 0")])
    }
    """
  #expect(sizes(source) == ["Page.swift:1: icon: 3", "Page.swift:2: a closure in icon: 1"])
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
      guard let first = items.first(where: { _ = Br(); return $0 > 1 }) else { return out }
      do { out.append(Span(children: [])) } catch {}
      return out + [Em(children: [])]
    }
    """
  #expect(sizes(source) == ["Page.swift:1: f: 6", "Page.swift:14: a closure in f: 1"])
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
      var title: Span { Span(children: []) }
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
      "Page.swift:1: banner: 2", "Page.swift:5: body: 2", "Page.swift:4: rule: 1",
      "Page.swift:8: title: 1", "Page.swift:9: init: 1", "Page.swift:13: render: 1",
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
  #expect(sizes(source) == ["Page.swift:8: page: 5", "Page.swift:3: init: 2"])
  let noParts = source.replacingOccurrences(of: ": FlowPart", with: "")
    .replacingOccurrences(of: ": PhrasingPart", with: "")
  #expect(sizes(noParts) == ["Page.swift:3: init: 2", "Page.swift:8: page: 2"])
}

/// Only the type's own inheritance clause makes a part: not a generic parameter's constraint, a `where` clause, a
/// protocol refining one, or a word in the body.
@Test(arguments: [
  ("struct List<Item: FlowPart>: Flow {}", [String]()),
  ("extension Box where T: FlowPart {}", []),
  ("protocol Tile: FlowPart {}", []),
  ("final class Kit {\n  class func make() -> some FlowPart { Card() }\n}", []),
  ("struct Card: Sendable, TypedHTML.FlowPart {}", ["1: Card"]),
  ("extension Kit.Badge: PhrasingPart where T: Sendable {}", ["1: Badge"]),
  ("enum Note<T>: PhrasingPart {}\nactor A {}", ["1: Note"]),
])
func aPartIsATypeWhoseInheritanceClauseNamesOne(source: String, want: [String]) {
  #expect(partDeclarations(in: lex(source)).map { "\($0.line): \($0.name)" } == want)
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
  #expect(sizes(source) == ["Page.swift:1: f: 2"])
  #expect(
    sizes("extension Kit {\n  func Div(children: [Int]) -> Hr { Hr() }\n}") == [
      "Page.swift:2: Div: 1"
    ])
}

@Test func aBodyOverTheLimitIsRefusedNamingItsFix() {
  let calls = Array(repeating: "Br()", count: 101).joined(separator: ", ")
  let source =
    "func short() -> P { P(children: []) }\nfunc page() -> P {\n  P(children: [\(calls)])\n}\n"
  #expect(
    refusals(source) == [
      "Page.swift:2: error: page builds 102 elements in one body (limit 100): split it into parts, each its own function"
    ])
  let atLimit = Array(repeating: "Br()", count: 99).joined(separator: ", ")
  #expect(refusals("func page() -> P {\n  P(children: [\(atLimit)])\n}\n") == [])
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
  let lines = lint(
    [(path: "/work/site/Sources/Site/Jobs.swift", text: source)], partSources: [],
    printsCounts: false, target: nil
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
    refusals(source) == [
      "Page.swift:1: error: page builds 108 elements in one body (limit 100): move the Section at line 6 (45 elements, class \"job-list\") into a part, e.g. JobList"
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
    refusals(source) == [
      "Page.swift:1: error: page builds 117 elements in one body (limit 100): move the Div at line 6 (10 elements) into a part"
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
    refusals(source) == [
      "Page.swift:1: error: list builds 109 elements in one body (limit 100): move the Div at line 3 (61 elements, id \"open-jobs\") into a part, e.g. OpenJobs"
    ])
}

@Test func aSuggestedNameIsNoElementsName() {
  let source = """
    func page() -> Body {
      Body(children: [Div(class: ["header"], children: [\(brs(60))]), \(brs(45))])
    }
    """
  #expect(
    refusals(source) == [
      "Page.swift:1: error: page builds 107 elements in one body (limit 100): move the Div at line 2 (61 elements, class \"header\") into a part, e.g. HeaderPart"
    ])
}

@Test func aBodyOfSingleElementsHasNoCut() {
  let source = "func page() -> P {\n  P(children: [\(brs(101))])\n}\n"
  let card = (path: "Card.swift", text: "struct Card: FlowPart {}\n")
  #expect(
    refusals(source, others: [card]) == [
      "Page.swift:1: error: page builds 102 elements in one body (limit 100): split it into parts, each its own function (see Card.swift:1)"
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
  let item = (path: "Item.swift", text: "struct Item: PhrasingPart {}\n")
  #expect(
    refusals(source, others: [item]) == [
      "Page.swift:3: error: 3 siblings at lines 3–5 have one shape (Li(A)): write one part and map an array of their values (see Item.swift:1)"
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
  #expect(refusals(source) == [])
}
