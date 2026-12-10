// Decision 35's source rules over Sources/TypedHTML: a value, once made, never changes, and nothing a render or a check
// does reaches outside the process; and decision 37's, no parameter defaulted to `.none`. Read by a small lexer rather
// than swift-syntax, which would be the package's first dependency: comments are dropped, a string literal is one token (the code inside its `\( )` is read), and each `{`
// is known to open a type's body or a block, so a `var` is judged only where it declares a stored property.

/// The names a render or a check never uses, each with what it would bring in: the same node must write the same
/// bytes and refusals in every run, and the library reaches nothing outside the process. `open` is refused only as a
/// call, `open(`, as it is also an access modifier.
let impureNames: [String: String] = [
  "Date": "a clock",
  "ContinuousClock": "a clock",
  "SuspendingClock": "a clock",
  "DispatchTime": "a clock",
  "clock_gettime": "a clock",
  "gettimeofday": "a clock",
  "mach_absolute_time": "a clock",
  "random": "randomness",
  "randomElement": "randomness",
  "shuffled": "randomness",
  "shuffle": "randomness",
  "SystemRandomNumberGenerator": "randomness",
  "arc4random": "randomness",
  "arc4random_uniform": "randomness",
  "UUID": "randomness",
  "FileManager": "the file system",
  "FileHandle": "the file system",
  "fopen": "the file system",
  "open": "the file system",
  "URLSession": "the network",
  "ProcessInfo": "the environment",
  "getenv": "the environment",
  "setenv": "the environment",
]

/// A rule broken on a line of a source file.
struct Finding: Equatable, CustomStringConvertible {
  let line: Int
  let problem: String
  let fix: String

  var description: String {
    "\(line): \(problem): \(fix)"
  }
}

/// Every source rule `source` breaks, in the order of its lines.
func sourceFindings(_ source: String) -> [Finding] {
  let tokens = lex(source)
  var findings: [Finding] = []
  var scopes: [Scope] = [.file]
  var pendingType: Scope?
  for (index, token) in tokens.enumerated() where token.kind != .string {
    let next = index + 1 < tokens.count ? tokens[index + 1] : nil
    switch token.text {
    case "{":
      scopes.append(pendingType ?? .block)
      pendingType = nil
    case "}":
      if scopes.count > 1 { scopes.removeLast() }
    case "struct", "enum", "class", "actor", "extension", "protocol":
      guard let next, next.kind == .word, !declarationKeywords.contains(next.text) else { break }
      pendingType = .type(name: next.text, isNoncopyable: false)
      let modifiers = modifiersBefore(index, in: tokens)
      if ["class", "actor"].contains(token.text)
        && (modifiers.contains("public") || modifiers.contains("open"))
      {
        findings.append(
          Finding(
            line: token.line, problem: "public \(token.text) \(next.text)",
            fix:
              "every public type is a struct or an enum: make it a struct, holding a class of lets inside if it needs one reference (decision 31)"
          ))
      }
    case "Copyable":
      if index > 0, tokens[index - 1].text == "~", case .type(let name, _) = pendingType {
        pendingType = .type(name: name, isNoncopyable: true)
      }
    case "var":
      if let finding = storedVar(at: index, in: tokens, scope: scopes[scopes.count - 1]) {
        findings.append(finding)
      }
    case "@unchecked":
      findings.append(
        Finding(
          line: token.line, problem: "@unchecked Sendable",
          fix: "hold only Sendable lets, so the compiler checks the conformance"))
    case "nonisolated"
    where next?.text == "(" && index + 2 < tokens.count && tokens[index + 2].text == "unsafe":
      findings.append(
        Finding(
          line: token.line, problem: "nonisolated(unsafe)",
          fix: "make the value a let of a Sendable type, which needs no exemption"))
    case "none"
    where [",", ")"].contains(next?.text ?? "") && index >= 3
      && tokens[index - 1].text.hasSuffix(".")
      && (tokens[index - 2].text == "=" || tokens[index - 3].text == "="):
      findings.append(
        Finding(
          line: token.line, problem: "a parameter defaulted to .none",
          fix:
            "write = nil: a .none default is a value each debug frame of each call keeps a slot for (decision 37)"
        ))
    case "import" where index == 0 || tokens[index - 1].text != ".":
      findings.append(
        Finding(
          line: token.line, problem: "import \(next?.text ?? "")",
          fix: "the library uses the standard library alone (decision 13)"))
    default:
      guard token.kind == .word, let what = impureNames[token.text],
        token.text != "open" || next?.text == "("
      else { break }
      findings.append(
        Finding(
          line: token.line, problem: "\(token.text) reaches \(what)",
          fix:
            "a render and a check depend on the node alone: take the value as a parameter from the site"
        ))
    }
  }
  return findings
}

/// What a `{` opens.
enum Scope: Equatable {
  case file
  case type(name: String, isNoncopyable: Bool)
  case block
}

/// Words after `struct`, `class` and the like that make them a modifier or a constraint, not a type's declaration
/// (`class func`, `class var`).
private let declarationKeywords: Set<String> = [
  "func", "var", "let", "subscript", "init", "deinit", "typealias", "case", "static", "final",
]

private let modifierWords: Set<String> = [
  "public", "open", "package", "internal", "fileprivate", "private", "set", "static", "class",
  "final",
  "override", "lazy", "weak", "unowned", "nonisolated", "unsafe", "mutating", "nonmutating",
  "dynamic",
  "(", ")",
]

/// The modifiers and attributes written before the declaration keyword at `index`.
private func modifiersBefore(_ index: Int, in tokens: [Token]) -> Set<String> {
  var words: Set<String> = []
  var position = index - 1
  while position >= 0,
    modifierWords.contains(tokens[position].text) || tokens[position].text.hasPrefix("@")
  {
    words.insert(tokens[position].text)
    position -= 1
  }
  return words
}

/// The finding for a `var` at `index` that declares a stored property or a global: none for a local, a computed
/// property, or an instance property of a noncopyable struct, whose one owner is the only one to see it change.
private func storedVar(at index: Int, in tokens: [Token], scope: Scope) -> Finding? {
  if scope == .block { return nil }
  let modifiers = modifiersBefore(index, in: tokens)
  let isStatic = modifiers.contains("static") || modifiers.contains("class")
  if !isStatic, case .type(_, isNoncopyable: true) = scope { return nil }
  guard isStored(after: index, in: tokens) else { return nil }
  let name = index + 1 < tokens.count ? tokens[index + 1].text : ""
  let line = tokens[index].line
  switch scope {
  case .file:
    return Finding(
      line: line, problem: "var \(name) at file scope, a global that changes",
      fix: "make it a let, or pass the value where it is needed")
  case .type(let type, _) where isStatic:
    return Finding(
      line: line, problem: "static var \(name) in \(type), state every caller shares",
      fix: "make it a static let, or a computed static var")
  case .type(let type, _):
    return Finding(
      line: line, problem: "stored var \(name) in \(type)",
      fix:
        "stored properties are let: build a new value instead, or make \(type) a ~Copyable struct if it gathers what one owner writes"
    )
  case .block:
    return nil
  }
}

/// Whether the `var` at `index` stores its value: an initial value, no body, or a body of `willSet` or `didSet`.
private func isStored(after index: Int, in tokens: [Token]) -> Bool {
  var depth = 0
  var previousLine = tokens[index].line
  for position in (index + 1)..<tokens.count {
    let token = tokens[position]
    if depth == 0 && token.kind != .string {
      if token.line > previousLine && !["{", "=", ".", "->", "&"].contains(token.text) {
        return true
      }
      switch token.text {
      case "=", ";", "}": return true
      case "{":
        let first = position + 1 < tokens.count ? tokens[position + 1].text : ""
        return first == "willSet" || first == "didSet"
      default: break
      }
    }
    switch token.text {
    case "(", "[": depth += 1
    case ")", "]": depth -= 1
    default: break
    }
    previousLine = token.line
  }
  return true
}

/// A word (an identifier, a keyword, an `@attribute`, a number), an operator or punctuation, or a whole string literal.
struct Token: Equatable {
  enum Kind {
    case word
    case symbol
    case string
  }

  let kind: Kind
  let text: String
  let line: Int
}

/// The tokens of Swift source, comments dropped.
func lex(_ source: String) -> [Token] {
  var lexer = Lexer(bytes: Array(source.utf8))
  lexer.code(untilParenthesis: false)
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
  mutating func code(untilParenthesis: Bool) {
    var depth = 0
    while let current = byte() {
      let start = position
      switch current {
      case 0x0A, 0x20, 0x09, 0x0D:
        advance()
      case UInt8(ascii: "/") where byte(1) == UInt8(ascii: "/"):
        while let next = byte(), next != 0x0A { advance() }
      case UInt8(ascii: "/") where byte(1) == UInt8(ascii: "*"):
        blockComment()
      case UInt8(ascii: "\""):
        string(hashes: 0)
      case UInt8(ascii: "#") where byte(1) == UInt8(ascii: "#") || byte(1) == UInt8(ascii: "\""):
        var hashes = 0
        while byte() == UInt8(ascii: "#") {
          hashes += 1
          advance()
        }
        string(hashes: hashes)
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

  private mutating func blockComment() {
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
  private mutating func string(hashes: Int) {
    let startLine = line
    let multiline = byte(1) == UInt8(ascii: "\"") && byte(2) == UInt8(ascii: "\"")
    let quotes = multiline ? 3 : 1
    for _ in 0..<quotes { advance() }
    let delimiter =
      Array(repeating: UInt8(ascii: "\""), count: quotes)
      + Array(repeating: UInt8(ascii: "#"), count: hashes)
    let escape = [UInt8(ascii: "\\")] + Array(repeating: UInt8(ascii: "#"), count: hashes)
    var inner: [Token] = []
    while byte() != nil {
      if matches(delimiter) {
        for _ in delimiter { advance() }
        break
      }
      if matches(escape) {
        for _ in escape { advance() }
        if byte() == UInt8(ascii: "(") {
          advance()
          let outer = tokens
          tokens = []
          code(untilParenthesis: true)
          inner += tokens
          tokens = outer
        } else if byte() != nil {
          advance()
        }
        continue
      }
      advance()
    }
    tokens.append(Token(kind: .string, text: "\"", line: startLine))
    tokens += inner
  }

  private func matches(_ sequence: [UInt8]) -> Bool {
    sequence.indices.allSatisfy { byte($0) == sequence[$0] }
  }
}

private let operatorBytes: Set<UInt8> = Set("=-+*/%<>!&|^~?.".utf8)
