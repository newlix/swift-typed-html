import Foundation
import SourceRules
import Testing

private func described(_ source: String) -> [String] {
  lex(source).map { "\($0.line) \($0.kind) \($0.text)" }
}

@Test func aBacktickInARegexLiteralIsTheLiteralsText() {
  #expect(
    described("let quoted = /a`b/\nlet x = 1") == [
      "1 word let", "1 word quoted", "1 symbol =", "1 regex a`b",
      "2 word let", "2 word x", "2 symbol =", "2 word 1",
    ])
  #expect(
    described("_ = #/a`b/#\nx") == [
      "1 word _", "1 symbol =", "1 regex a`b", "2 word x",
    ])
}

@Test func aBacktickInAStringIsTheStringsText() {
  #expect(described("_ = \"a`b\"\nx") == ["1 word _", "1 symbol =", "1 string a`b", "2 word x"])
}

@Test func anUnpairedBacktickIsASymbolOfItsOwn() {
  #expect(described("let x = `") == ["1 word let", "1 word x", "1 symbol =", "1 symbol `"])
  #expect(
    described("a ` b\nc `") == ["1 word a", "1 symbol `", "1 word b", "2 word c", "2 symbol `"])
}

@Test func aRawIdentifierIsOneWord() {
  #expect(
    described("func `two words`() {}\n`class`") == [
      "1 word func", "1 word `two words`", "1 symbol (", "1 symbol )", "1 symbol {", "1 symbol }",
      "2 word `class`",
    ])
}

/// A regex literal's quote, comment opener or slash is its text: none starts a string or a comment.
@Test func aRegexLiteralHidesWhatWouldStartAStringOrAComment() {
  #expect(
    described(#"_ = #/\/\*"(?s:.*?)\*\//#, /a\/"b/"# + "\nx") == [
      "1 word _", "1 symbol =", #"1 regex \/\*"(?s:.*?)\*\/"#, "1 symbol ,", #"1 regex a\/"b"#,
      "2 word x",
    ])
  #expect(described("_ = ##/a/#b/##") == ["1 word _", "1 symbol =", "1 regex a/#b"])
  #expect(
    described("_ = #/\nab\n/#\nx") == ["1 word _", "1 symbol =", "1 regex \nab\n", "4 word x"])
}

@Test func aSlashAfterAValueDivides() {
  #expect(
    described("a / b / c") == ["1 word a", "1 symbol /", "1 word b", "1 symbol /", "1 word c"])
  #expect(described("a/b/c") == ["1 word a", "1 symbol /", "1 word b", "1 symbol /", "1 word c"])
  #expect(
    described("(a)/2/3") == [
      "1 symbol (", "1 word a", "1 symbol )", "1 symbol /", "1 word 2", "1 symbol /", "1 word 3",
    ])
}

@Test func aSlashAfterAKeywordOrAnOperatorOpensARegex() {
  #expect(described("return /a/") == ["1 word return", "1 regex a"])
  #expect(described("[/a/]") == ["1 symbol [", "1 regex a", "1 symbol ]"])
}

@Test func aSlashAfterAClosedValueDivides() {
  #expect(described("x[0]/2/3").filter { $0.contains("regex") } == [])
  #expect(described("f {}/2/3").filter { $0.contains("regex") } == [])
  #expect(described("\"s\"/2/3").filter { $0.contains("regex") } == [])
  #expect(described("_ = / a/").filter { $0.contains("regex") } == [])
}

/// Swift reads a bare `/` before an unbalanced `)` as an operator passed as a function.
@Test func aSlashBeforeAnUnbalancedParenthesisIsAnOperator() {
  #expect(
    described("x.reduce(1, /) // product") == [
      "1 word x", "1 symbol .", "1 word reduce", "1 symbol (", "1 word 1", "1 symbol ,",
      "1 symbol /",
      "1 symbol )",
    ])
}

@Test func aSlashWithNoClosingSlashOnItsLineIsAnOperator() {
  #expect(described("_ = /a\\\nb/").filter { $0.contains("regex") } == [])
  #expect(
    described("_ = /a\nb/") == [
      "1 word _", "1 symbol =", "1 symbol /", "1 word a", "2 word b", "2 symbol /",
    ])
  #expect(described("_ = #/a") == ["1 word _", "1 symbol =", "1 word #", "1 symbol /", "1 word a"])
}

@Test func hashesBeforeAWordAreNoString() {
  #expect(described("##x\ny") == ["1 word #", "1 word #x", "2 word y"])
}

/// Every prefix of real files, each cut anywhere (in a string, a comment, an escape, a UTF-8 sequence), lexes
/// without trapping: a malformed source is read as far as it goes.
@Test(arguments: [
  "Sources/SourceRules/Lexer.swift",
  "Sources/SourceRules/Declarations.swift",
  "Tests/SourceRulesTests/LexerTests.swift",
  "Tests/AcceptanceTests/RenderTests.swift",
  "Tests/PluginFixture/Sources/Site/Page.swift",
])
func everyPrefixOfARealFileLexes(file: String) throws {
  let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
    .deletingLastPathComponent().deletingLastPathComponent()
  let bytes = Array(try Data(contentsOf: root.appending(path: file)))
  for end in 0...bytes.count {
    _ = lex(String(decoding: bytes[..<end], as: UTF8.self))
  }
}
