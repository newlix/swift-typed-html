import Foundation
import SourceRules
import Testing

// Decision 35.

/// TypedHTML imports the rules it shares with the lint, `AttributeRules`, which imports nothing (decision 13).
@Test(
  arguments: [("TypedHTML", ["AttributeRules"]), ("AttributeRules", [])] as [(String, Set<String>)])
func theLibraryBreaksNoSourceRule(target: String, allowedImports: Set<String>) throws {
  let sources = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent().appendingPathComponent("Sources/\(target)")
  let files = try FileManager.default.contentsOfDirectory(atPath: sources.path).filter {
    $0.hasSuffix(".swift")
  }
  #expect(files.count >= 2)
  var findings: [String] = []
  for file in files.sorted() {
    let source = try String(contentsOf: sources.appendingPathComponent(file), encoding: .utf8)
    findings += sourceFindings(lex(source), allowedImports: allowedImports).map {
      "Sources/\(target)/\(file):\($0)"
    }
    // A consumer of TypedHTML never imports the module or sees its names.
    for line in source.split(separator: "\n") where line.contains("import AttributeRules") {
      #expect(
        line == "internal import AttributeRules", "\(file): write internal import AttributeRules")
    }
  }
  #expect(findings == [])
}

/// What a consumer applies the rules with; the rest is `package`, `typedhtml-lint`'s and this package's tests'.
@Test func thePublicSurfaceIsTheLexerAndTheRules() throws {
  let sources = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
    .deletingLastPathComponent().deletingLastPathComponent().appending(path: "Sources/SourceRules")
  var declared: Set<String> = []
  for file in try FileManager.default.contentsOfDirectory(atPath: sources.path)
  where file.hasSuffix(".swift") {
    let tokens = lex(try String(contentsOf: sources.appending(path: file), encoding: .utf8))
    for (index, token) in tokens.enumerated() where token.kind == .word && token.text == "public" {
      guard
        let keyword = tokens[(index + 1)...].firstIndex(where: {
          ["struct", "enum", "func", "let", "var", "init", "class", "protocol", "typealias"]
            .contains($0.text)
        })
      else { continue }
      declared.insert(tokens[keyword].text == "init" ? "init" : tokens[keyword + 1].text)
    }
  }
  #expect(
    declared == [
      "Token", "Kind", "kind", "text", "line", "lex", "SourceFinding", "problem", "fix", "init",
      "description", "sourceFindings",
    ])
}

@Test(
  arguments: [
    ("struct A {\n  var x: Int\n}", "2: stored var x in A"),
    ("struct A {\n  var x = 0\n}", "2: stored var x in A"),
    ("struct A {\n  private(set) var x: Int\n}", "2: stored var x in A"),
    ("final class A {\n  var x: [Int] = []\n}", "2: stored var x in A"),
    ("struct A {\n  lazy var x = 0\n}", "2: stored var x in A"),
    ("struct A {\n  let brace = /}/\n  var x = 0\n}", "3: stored var x in A"),
    ("struct A {\n  var x: Int {\n    didSet {}\n  }\n}", "2: stored var x in A"),
    ("struct A {\n  struct B {\n    var y: Int\n  }\n}", "3: stored var y in B"),
    ("enum A {\n  static var x = 0\n}", "2: static var x in A, state every caller shares"),
    (
      "extension A {\n  static var cache: [Int] = []\n}",
      "2: static var cache in A, state every caller shares"
    ),
    (
      "struct A: ~Copyable {\n  static var x = 0\n}",
      "2: static var x in A, state every caller shares"
    ),
    ("var counter = 0", "1: var counter at file scope, a global that changes"),
    ("final class A: @unchecked Sendable {}", "1: @unchecked Sendable"),
    ("nonisolated(unsafe) let shared = 0", "1: nonisolated(unsafe)"),
    ("public final class A {}", "1: public class A"),
    ("public class A {}", "1: public class A"),
    ("open class A {}", "1: public class A"),
    ("@_spi(Raw) public actor A {}", "1: public actor A"),
    ("import Foundation", "1: import Foundation"),
    ("let x = Int.random(in: 0..<2)", "1: random reaches randomness"),
    ("let fd = open(\"/x\", 0)", "1: open reaches the file system"),
    ("let s = \"at \\(Date())\"", "1: Date reaches a clock"),
    ("func f(a: Int? = .none, b: Int) {}", "1: a parameter defaulted to .none"),
    ("init(\n  a: Int,\n  b: ARIA? = Optional.none\n) {}", "3: a parameter defaulted to .none"),
    ("func f(a: Int? = Int?.none) {}", "1: a parameter defaulted to .none"),
    ("@_spi(Raw) import Foundation", "1: import Foundation"),
  ])
func aPlantedLineIsRefused(source: String, want: String) {
  let got = sourceFindings(lex(source)).map { "\($0.line): \($0.problem)" }
  #expect(got == [want])
}

@Test(arguments: impureNames.keys.sorted().filter { $0 != "open" })
func eachImpureNameIsRefused(name: String) {
  let got = sourceFindings(lex("func f() {\n  _ = \(name)()\n}")).map(\.problem)
  #expect(got == ["\(name) reaches \(impureNames[name] ?? "")"])
}

@Test(
  arguments: [
    "struct A {\n  var x: Int { 1 }\n}",
    "struct A {\n  var x: Int {\n    get { 1 }\n    set {}\n  }\n}",
    "struct A {\n  func f() {\n    var y = 0\n    y += 1\n  }\n}",
    "struct A {\n  let x = {\n    var y = 0\n    return y\n  }()\n}",
    "struct A: ~Copyable {\n  var bytes: [UInt8] = []\n}",
    "struct A: Sendable, ~Copyable {\n  private var bytes: [UInt8] = []\n}",
    "protocol P {\n  var x: Int { get }\n}",
    "enum A {\n  static var x: Int { 1 }\n}",
    "let s = \"var x = Date() // open(\"",
    "let s = #\"\"var\" \\(Date())\"#",
    "let s = \"\"\"\n  var x = 0\n  \"\"\"",
    "// var x = Date()\nlet y = 0",
    "/* var /* nested */ Date() */\nlet y = 0",
    "final class Storage: Sendable {\n  let x: Int\n}",
    "struct B {\n  let `class`: [Int]\n  func f() { walker.visit(open) }\n  init(open: Int) { self.class = [open] }\n}",
    "public struct A {}\npublic enum B {}\nfinal class C {}",
    "let randomness = 0",
    "extension Icons {\n  public static func shuffle() -> SVG { svg }\n}",
    "func f(a: Int? = nil) {\n  let b: Int? = .none\n  g(x: .none, y: b)\n  if case .none = a {}\n}",
  ])
func aCleanShapeIsNotRefused(source: String) {
  #expect(sourceFindings(lex(source)).map(\.description) == [])
}

@Test func anAllowedImportPassesAndTheFixNamesTheAllowed() {
  let got = sourceFindings(
    lex("import TypedHTML\n@_spi(Raw) import TypedHTML\nimport Foundation"),
    allowedImports: ["TypedHTML", "CiderKit"])
  #expect(
    got.map(\.description) == [
      "3: import Foundation: the library uses the standard library, CiderKit, TypedHTML alone, so a render reads nothing but the node (TypedHTML's decision 13)"
    ])
}

/// An acceptance test goes in through what a site calls and reads the result back the same way: it sees no
/// internal name, so a redesign inside the library leaves it standing.
@Test func theAcceptanceTestsImportOnlyWhatASiteImports() throws {
  let tests = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
    .deletingLastPathComponent().appending(path: "AcceptanceTests")
  let allowed: Set<String> = [
    "import TypedHTML", "@_spi(Raw) import TypedHTML", "import Testing", "import Foundation",
  ]
  var refused: [String] = []
  for file in try FileManager.default.contentsOfDirectory(atPath: tests.path).sorted()
  where file.hasSuffix(".swift") {
    let source = try String(contentsOf: tests.appending(path: file), encoding: .utf8)
    for (index, line) in source.split(separator: "\n", omittingEmptySubsequences: false)
      .enumerated()
    where line.contains("import ") && !line.hasPrefix("//") && !line.hasPrefix(" ")
      && !allowed.contains(String(line))
    {
      refused.append("Tests/AcceptanceTests/\(file):\(index + 1): \(line)")
    }
  }
  #expect(
    refused == [],
    "an acceptance test imports what a site imports: TypedHTML (or its Raw SPI), Testing, Foundation; move a test of an internal to a unit test target"
  )
}
