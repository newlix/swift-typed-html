// Not swift-syntax, which a consuming package would download and build for one check (decision 40).

/// A word (an identifier, a keyword, an `@attribute`, a number), an operator or punctuation, or a whole string literal,
/// whose text is what stands between its delimiters, as written.
public struct Token: Equatable, Sendable {
  public enum Kind: Sendable {
    case word
    case symbol
    case string
  }

  public let kind: Kind
  public let text: String
  public let line: Int
}

/// The tokens of Swift source, comments dropped.
public func lex(_ source: String) -> [Token] {
  var lexer = Lexer(bytes: Array(source.utf8))
  lexer.readCode(untilParenthesis: false)
  return lexer.finish()
}

private struct Lexer: ~Copyable {
  let bytes: [UInt8]
  private var position = 0
  private var line = 1
  private var tokens: [Token] = []

  init(bytes: [UInt8]) {
    self.bytes = bytes
  }

  consuming func finish() -> [Token] {
    tokens
  }

  private func byte(_ offset: Int = 0) -> UInt8? {
    position + offset < bytes.count ? bytes[position + offset] : nil
  }

  private func isWordByte(_ byte: UInt8) -> Bool {
    (byte >= 0x30 && byte <= 0x39) || (byte >= 0x41 && byte <= 0x5A)
      || (byte >= 0x61 && byte <= 0x7A)
      || byte == 0x5F || byte >= 0x80
  }

  private mutating func advance() {
    if bytes[position] == 0x0A { line += 1 }
    position += 1
  }

  private func text(from start: Int) -> String {
    String(decoding: bytes[start..<position], as: UTF8.self)
  }

  /// Reads code to the end, or with `untilParenthesis` to the `)` that closes a string's `\(`.
  mutating func readCode(untilParenthesis: Bool) {
    var depth = 0
    while let current = byte() {
      let start = position
      switch current {
      case 0x0A, 0x20, 0x09, 0x0D:
        advance()
      case UInt8(ascii: "/") where byte(1) == UInt8(ascii: "/"):
        while let next = byte(), next != 0x0A { advance() }
      case UInt8(ascii: "/") where byte(1) == UInt8(ascii: "*"):
        skipBlockComment()
      case UInt8(ascii: "\""):
        readString(hashes: 0)
      case UInt8(ascii: "#") where byte(1) == UInt8(ascii: "#") || byte(1) == UInt8(ascii: "\""):
        var hashes = 0
        while byte() == UInt8(ascii: "#") {
          hashes += 1
          advance()
        }
        readString(hashes: hashes)
      case UInt8(ascii: "`"):
        advance()
        while let next = byte(), next != UInt8(ascii: "`") { advance() }
        advance()
        tokens.append(Token(kind: .word, text: text(from: start), line: line))
      case UInt8(ascii: "@"), UInt8(ascii: "#"), UInt8(ascii: "$"):
        advance()
        while let next = byte(), isWordByte(next) { advance() }
        tokens.append(Token(kind: .word, text: text(from: start), line: line))
      case _ where isWordByte(current):
        while let next = byte(), isWordByte(next) { advance() }
        tokens.append(Token(kind: .word, text: text(from: start), line: line))
      case _ where operatorBytes.contains(current):
        while let next = byte(), operatorBytes.contains(next),
          !(next == UInt8(ascii: "/")
            && [UInt8(ascii: "/"), UInt8(ascii: "*")].contains(byte(1) ?? 0))
        {
          advance()
        }
        tokens.append(Token(kind: .symbol, text: text(from: start), line: line))
      default:
        if untilParenthesis && current == UInt8(ascii: ")") {
          if depth == 0 {
            advance()
            return
          }
          depth -= 1
        }
        if untilParenthesis && current == UInt8(ascii: "(") { depth += 1 }
        advance()
        tokens.append(Token(kind: .symbol, text: text(from: start), line: line))
      }
    }
  }

  private mutating func skipBlockComment() {
    var depth = 0
    while byte() != nil {
      if byte() == UInt8(ascii: "/") && byte(1) == UInt8(ascii: "*") {
        depth += 1
        advance()
      } else if byte() == UInt8(ascii: "*") && byte(1) == UInt8(ascii: "/") {
        depth -= 1
        advance()
        if depth == 0 {
          advance()
          return
        }
      }
      advance()
    }
  }

  /// A string literal from its opening quote, `hashes` `#`s already read: one token, the code in each `\(` read too.
  private mutating func readString(hashes: Int) {
    let startLine = line
    let multiline = byte(1) == UInt8(ascii: "\"") && byte(2) == UInt8(ascii: "\"")
    let quotes = multiline ? 3 : 1
    for _ in 0..<quotes { advance() }
    let delimiter =
      Array(repeating: UInt8(ascii: "\""), count: quotes)
      + Array(repeating: UInt8(ascii: "#"), count: hashes)
    let escape = [UInt8(ascii: "\\")] + Array(repeating: UInt8(ascii: "#"), count: hashes)
    var inner: [Token] = []
    let contentStart = position
    var contentEnd = bytes.count
    while byte() != nil {
      if matches(delimiter) {
        contentEnd = position
        for _ in delimiter { advance() }
        break
      }
      if matches(escape) {
        for _ in escape { advance() }
        if byte() == UInt8(ascii: "(") {
          advance()
          let outer = tokens
          tokens = []
          readCode(untilParenthesis: true)
          inner += tokens
          tokens = outer
        } else if byte() != nil {
          advance()
        }
        continue
      }
      advance()
    }
    tokens.append(
      Token(
        kind: .string, text: String(decoding: bytes[contentStart..<contentEnd], as: UTF8.self),
        line: startLine))
    tokens += inner
  }

  private func matches(_ sequence: [UInt8]) -> Bool {
    sequence.indices.allSatisfy { byte($0) == sequence[$0] }
  }
}

private let operatorBytes: Set<UInt8> = Set("=-+*/%<>!&|^~?.".utf8)
