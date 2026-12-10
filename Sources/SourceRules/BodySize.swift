// Decision 40's body size rule: one function body builds a bounded number of elements, as a debug build keeps every
// value a one-expression page builds in that function's frame (decision 31) and the type checker solves its
// expression as one system (decision 37). Counted per body over the lexer's tokens: a closure is a body of its own (it
// is its own function, frame and, for a multi-statement closure, its own type check), a block of `if`, `for`, `switch`
// and the like belongs to the body around it.

/// The most element and part inits one body may call, measured in decision 40.
public let bodyElementLimit = 100

/// One body and the element and part inits written directly in it (not in a closure inside it).
public struct BodySize: Equatable, Sendable {
  /// What the body belongs to: a function's or property's name, `init`, or `a closure in <name>`.
  public let name: String
  /// The line its declaration, or its closure's `{`, starts on.
  public let line: Int
  public let elements: Int
}

/// The types of `tokens` that conform to `FlowPart` or `PhrasingPart` in their declaration or an extension
/// (`struct Field: FlowPart {`, `extension Field: FlowPart {}`): a part's init builds its content when it is called,
/// so it counts as an element where it is called.
public func partTypeNames(in tokens: [Token]) -> Set<String> {
  var names: Set<String> = []
  for (index, token) in tokens.enumerated()
  where typeKeywords.contains(token.text) && index + 1 < tokens.count {
    let name = tokens[index + 1]
    guard name.kind == .word else { continue }
    var position = index + 2
    while position < tokens.count, tokens[position].text != "{", tokens[position].text != "}" {
      if partProtocols.contains(tokens[position].text) {
        names.insert(name.text)
        break
      }
      position += 1
    }
  }
  return names
}

/// Each body of `tokens` and how many inits of `builders` (element and part type names) it calls.
public func bodySizes(_ tokens: [Token], builders: Set<String>) -> [BodySize] {
  var counter = BodyCounter(tokens: tokens, builders: builders)
  counter.run()
  return counter.finish()
}

/// The finding for each body over `limit`, in the order of its lines: `<line>: <name> builds <n> elements in one body
/// (limit <limit>): split it into parts, each its own function`.
public func bodySizeFindings(
  _ tokens: [Token], builders: Set<String>, limit: Int = bodyElementLimit
) -> [String] {
  bodySizes(tokens, builders: builders).filter { $0.elements > limit }.sorted { $0.line < $1.line }
    .map {
      "\($0.line): \($0.name) builds \($0.elements) elements in one body (limit \(limit)): split it into parts, each its own function"
    }
}

private let typeKeywords: Set<String> = ["struct", "enum", "class", "actor", "extension"]
private let partProtocols: Set<String> = ["FlowPart", "PhrasingPart"]

/// The words after which the next `{` at the same depth opens a block of the body around it (or a type's scope).
private let blockKeywords: Set<String> = [
  "if", "guard", "else", "for", "while", "repeat", "do", "catch", "switch", "defer",
  "struct", "enum", "class", "actor", "extension", "protocol",
]

/// An accessor, whose `{` opens a block of its property's body.
private let accessors: Set<String> = ["get", "set", "willSet", "didSet", "_read", "_modify"]

/// The words before a `let` or `var` that bind a pattern in a condition, not declare a property.
private let patternBefore: Set<String> = ["if", "guard", "while", "case", ",", "catch", "(", "for"]

/// The words that start a declaration and so end the stored property initializer before them.
private let declarationStarts: Set<String> = [
  "var", "let", "func", "init", "deinit", "subscript", "case", "struct", "enum", "class", "actor",
  "extension", "protocol", "typealias",
]

private struct BodyCounter: ~Copyable {
  /// What a `{` opened: a body counted on its own, or a block of the frame below it.
  enum Frame {
    case body(index: Int)
    case block
  }

  /// What the next `{` at `depth` opens, set by a declaration or a statement keyword.
  struct Pending {
    let body: (name: String, line: Int)?
    let depth: Int
    /// A `var` or `let`: its `{` opens a computed property only before its `=` and on its own line.
    let isProperty: Bool
    let line: Int
  }

  let tokens: [Token]
  let builders: Set<String>
  private var bodies: [BodySize] = []
  private var counts: [Int] = []
  private var frames: [Frame] = []
  private var pending: Pending?
  private var depth = 0
  /// A stored property's or a global's initializer, which is a body of its own with no `{`, and the frame count it
  /// was declared at.
  private var initializer: (index: Int, frames: Int)?

  init(tokens: [Token], builders: Set<String>) {
    self.tokens = tokens
    self.builders = builders
  }

  consuming func finish() -> [BodySize] {
    zip(bodies, counts).map { BodySize(name: $0.name, line: $0.line, elements: $1) }
  }

  /// The body a call at this point counts in: the innermost `{` body, else a property's initializer being read.
  private var currentBody: Int? {
    for frame in frames.reversed() {
      if case .body(let index) = frame { return index }
    }
    return initializer?.index
  }

  private mutating func record(_ name: String, line: Int) -> Int {
    bodies.append(BodySize(name: name, line: line, elements: 0))
    counts.append(0)
    return bodies.count - 1
  }

  mutating func run() {
    for (index, token) in tokens.enumerated() where token.kind != .string {
      let previous = index > 0 ? tokens[index - 1].text : ""
      let next = index + 1 < tokens.count ? tokens[index + 1] : nil
      if let property = pending, property.isProperty, token.line > property.line {
        pending = nil
      }
      if initializer != nil, declarationStarts.contains(token.text), previous != ".",
        initializer?.frames == frames.count
      {
        initializer = nil
      }
      // A keyword written as an argument label or a member (`class:`, `for:`, `.default`) is a name.
      let isName = next?.text == ":" || previous == "."
      switch token.text {
      case _ where isName && token.kind == .word && !builders.contains(token.text):
        break
      case "(", "[":
        depth += 1
      case ")", "]":
        depth -= 1
      case "{":
        if let opener = pending, opener.depth == depth {
          if let body = opener.body {
            frames.append(.body(index: record(body.name, line: body.line)))
          } else {
            frames.append(.block)
          }
        } else {
          let around = currentBody.map { bodies[$0].name } ?? "the file"
          let name = around.hasPrefix("a closure in ") ? around : "a closure in \(around)"
          frames.append(.body(index: record(name, line: token.line)))
        }
        pending = nil
      case "}":
        if !frames.isEmpty { frames.removeLast() }
        if let declared = initializer, declared.frames > frames.count { initializer = nil }
        pending = nil
      case "=":
        guard let property = pending, property.isProperty else { break }
        pending = nil
        if currentBody == nil, let body = property.body {
          initializer = (record(body.name, line: body.line), frames.count)
        }
      case "func" where next != nil:
        pending = Pending(
          body: (next?.text ?? "", token.line), depth: depth, isProperty: false, line: token.line)
      case _ where ["init", "deinit", "subscript"].contains(token.text):
        pending = Pending(
          body: (token.text, token.line), depth: depth, isProperty: false, line: token.line)
      case _
      where ["var", "let"].contains(token.text) && !patternBefore.contains(previous)
        && next?.kind == .word:
        pending = Pending(
          body: (next?.text ?? "", token.line), depth: depth, isProperty: true, line: token.line)
      case _ where blockKeywords.contains(token.text):
        pending = Pending(body: nil, depth: depth, isProperty: false, line: token.line)
      case _ where accessors.contains(token.text) && next?.text == "{":
        pending = Pending(body: nil, depth: depth, isProperty: false, line: token.line)
      default:
        guard token.kind == .word, builders.contains(token.text), next?.text == "(",
          previous != "." || (index >= 2 && tokens[index - 2].text == "TypedHTML"),
          let body = currentBody
        else { break }
        counts[body] += 1
      }
    }
  }
}
