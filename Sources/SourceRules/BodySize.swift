// Decision 40's body size rule.

/// Measured in decision 40.
package let bodyElementLimit = 100

/// `elements` counts the inits written directly in the body, not in a closure inside it.
package struct BodySize: Equatable, Sendable {
  /// What the body belongs to: a function's or property's name, `init`, or `a closure in <name>`.
  package let name: String
  /// The declaration's line, or its closure's `{`.
  package let line: Int
  package let elements: Int
}

/// One init call a body counts, placed in the tree its argument lists nest.
struct ElementCall {
  let name: String
  let line: Int
  let body: Int
  /// The call whose argument list holds this one in the same body.
  let parent: Int?
  /// The innermost `(` or `[` around the call, so calls sharing it are siblings.
  let container: Int?
  let isInChildren: Bool
  let firstToken: Int
}

/// Each type declared `FlowPart` or `PhrasingPart`, at its keyword's line, in the order written.
package func partDeclarations(in tokens: [Token]) -> [(name: String, line: Int)] {
  var declarations: [(name: String, line: Int)] = []
  for (index, token) in tokens.enumerated()
  where token.kind == .word && typeKeywords.contains(token.text) && index + 1 < tokens.count {
    let name = tokens[index + 1]
    guard name.kind == .word else { continue }
    var position = index + 2
    while position < tokens.count, tokens[position].text != "{", tokens[position].text != "}" {
      if partProtocols.contains(tokens[position].text) {
        declarations.append((name.text, token.line))
        break
      }
      position += 1
    }
  }
  return declarations
}

package func bodySizes(_ tokens: [Token], builders: Set<String>) -> [BodySize] {
  scan(tokens, builders: builders).sizes
}

func scan(_ tokens: [Token], builders: Set<String>) -> (
  sizes: [BodySize], calls: [ElementCall], callEnds: [Int: Int]
) {
  var counter = BodyCounter(tokens: tokens, builders: builders)
  counter.run()
  return counter.finish()
}

/// One refusal of a file: `text` follows its line.
struct Finding {
  enum Rule {
    case bodySize
    case repeatedShape
    /// `consumerFindings`'.
    case consumer
  }

  let rule: Rule
  let line: Int
  let text: String

  var lineAndText: String {
    "\(line): \(text)"
  }
}

/// Both rules over one scan of a file, and the sizes `--counts` prints.
func findings(
  _ tokens: [Token], builders: Set<String>, limit: Int = bodyElementLimit, example: String?
) -> (sizes: [BodySize], findings: [Finding]) {
  let scanned = scan(tokens, builders: builders)
  let tree = CallTree(calls: scanned.calls)
  var found: [Finding] = []
  for (body, size) in scanned.sizes.enumerated() where size.elements > limit {
    let over =
      "\(size.name) builds \(size.elements) elements in one body (limit \(limit))"
    guard let cut = tree.cut(body: body, elements: size.elements, limit: limit) else {
      found.append(
        Finding(
          rule: .bodySize, line: size.line,
          text: over + ": split it into parts, each its own function" + see(example)))
      continue
    }
    let call = scanned.calls[cut]
    let literal = nameLiteral(tokens[call.firstToken..<(scanned.callEnds[cut] ?? tokens.count)])
    let described = literal.map { ", \($0.attribute) \"\($0.value)\"" } ?? ""
    let suggested =
      literal.flatMap { partName($0.value, taken: builders) }.map { ", e.g. \($0)" } ?? ""
    found.append(
      Finding(
        rule: .bodySize, line: size.line,
        text: over
          + ": move the \(call.name) at line \(call.line) (\(tree.elements(cut)) elements\(described)) into a part\(suggested)"
          + see(example)))
  }
  for run in tree.repeatedShapes() {
    let first = tree.calls[run[0]]
    let last = tree.calls[run[run.count - 1]]
    let lines = first.line == last.line ? "line \(first.line)" : "lines \(first.line)–\(last.line)"
    found.append(
      Finding(
        rule: .repeatedShape, line: first.line,
        text:
          "\(run.count) siblings at \(lines) have one shape (\(tree.shape(run[0]))): write one part and map an array of their values"
          + see(example)))
  }
  let ordered = found.enumerated().sorted {
    ($0.element.line, $0.offset) < ($1.element.line, $1.offset)
  }
  return (scanned.sizes, ordered.map(\.element))
}

/// `example` is the `<file>:<line>` of a part (`examplePlace`), named at the end of each finding.
package func bodySizeFindings(
  _ tokens: [Token], builders: Set<String>, limit: Int = bodyElementLimit, example: String? = nil
) -> [String] {
  findings(tokens, builders: builders, limit: limit, example: example).findings
    .filter { $0.rule == .bodySize }.map(\.lineAndText)
}

/// Runs of `repeatedShapeMinimum.siblings` or more calls side by side in one list whose element trees match.
package func repeatedShapeFindings(
  _ tokens: [Token], builders: Set<String>, example: String? = nil
) -> [String] {
  findings(tokens, builders: builders, example: example).findings
    .filter { $0.rule == .repeatedShape }.map(\.lineAndText)
}

/// At least 3 siblings of at least 2 elements each: a list of single elements (cells, items of text) differs in its
/// text alone, and a part for one element adds a name and no structure.
let repeatedShapeMinimum = (siblings: 3, elements: 2)

private func see(_ example: String?) -> String {
  example.map { " (see \($0))" } ?? ""
}

/// The first `class:` literal of a call's arguments, its own before its children's, else the first `id:`: a class
/// names a kind, as a part does, and an id one instance.
private func nameLiteral(_ tokens: ArraySlice<Token>) -> (attribute: String, value: String)? {
  for attribute in ["class", "id"] {
    for index in tokens.indices.dropLast(2)
    where tokens[index].kind == .word && tokens[index].text == attribute
      && tokens[index + 1].text == ":"
    {
      var value = index + 2
      if tokens[value].text == "[", value + 1 < tokens.endIndex { value += 1 }
      let token = tokens[value]
      if token.kind == .string, !token.text.isEmpty, !token.text.contains("\\") {
        return (attribute, token.text)
      }
    }
  }
  return nil
}

/// UpperCamelCase from a class or id's words: "job-card" is JobCard, and "header" HeaderPart, as a part named for an
/// element or a part already counted would hide it.
private func partName(_ literal: String, taken: Set<String>) -> String? {
  let words = literal.split(whereSeparator: { !($0.isLetter || $0.isNumber) })
  guard let first = words.first?.first, first.isLetter else { return nil }
  let name = words.map { $0.prefix(1).uppercased() + $0.dropFirst() }.joined()
  return taken.contains(name) ? name + "Part" : name
}

struct CallTree {
  let calls: [ElementCall]
  private let children: [[Int]]
  private let subtreeSizes: [Int]

  init(calls: [ElementCall]) {
    self.calls = calls
    var children = Array(repeating: [Int](), count: calls.count)
    for (index, call) in calls.enumerated() {
      if let parent = call.parent { children[parent].append(index) }
    }
    // A parent's call comes before its children's, so a reverse pass sums each subtree once.
    var sizes = Array(repeating: 1, count: calls.count)
    for index in calls.indices.reversed() {
      if let parent = calls[index].parent { sizes[parent] += sizes[index] }
    }
    self.children = children
    self.subtreeSizes = sizes
  }

  func elements(_ call: Int) -> Int {
    subtreeSizes[call]
  }

  private func depth(_ call: Int) -> Int {
    var depth = 0
    var current = calls[call].parent
    while let parent = current {
      depth += 1
      current = calls[parent].parent
    }
    return depth
  }

  /// The subtree to move, which leaves the part's one call in its place. Only an element of a `children:` list: a
  /// typed field (`items: [Li]`, `summary:`) takes no part. Of those, one that brings the body to the limit and is
  /// itself within it, nearest the body's top, then the smaller; else the largest within the limit, which shrinks the
  /// body most. A single element is no cut: its part's call counts as much.
  func cut(body: Int, elements: Int, limit: Int) -> Int? {
    let candidates = calls.indices.filter {
      calls[$0].body == body && calls[$0].isInChildren && (2...limit).contains(subtreeSizes[$0])
    }
    let enough = candidates.filter { elements - subtreeSizes[$0] + 1 <= limit }
    if !enough.isEmpty {
      return enough.min { (depth($0), subtreeSizes[$0], $0) < (depth($1), subtreeSizes[$1], $1) }
    }
    return candidates.min { (-subtreeSizes[$0], $0) < (-subtreeSizes[$1], $1) }
  }

  /// `Name` for a call building nothing else, `Name(Child, Child)` for one that does.
  func shape(_ call: Int) -> String {
    let inner = children[call].map(shape)
    return calls[call].name + (inner.isEmpty ? "" : "(" + inner.joined(separator: ", ") + ")")
  }

  func repeatedShapes() -> [[Int]] {
    var groups: [String: [Int]] = [:]
    var order: [String] = []
    for (index, call) in calls.enumerated() {
      guard let container = call.container else { continue }
      let key = "\(call.body) \(container)"
      if groups[key] == nil { order.append(key) }
      groups[key, default: []].append(index)
    }
    var runs: [[Int]] = []
    for key in order {
      var shapes: [(shape: String, calls: [Int])] = []
      for index in groups[key] ?? [] {
        let shape = shape(index)
        if shapes.last?.shape == shape {
          shapes[shapes.count - 1].calls.append(index)
        } else {
          shapes.append((shape, [index]))
        }
      }
      runs += shapes.map(\.calls).filter {
        $0.count >= repeatedShapeMinimum.siblings
          && subtreeSizes[$0[0]] >= repeatedShapeMinimum.elements
      }
    }
    return runs.sorted { calls[$0[0]].firstToken < calls[$1[0]].firstToken }
  }
}

private let typeKeywords: Set<String> = ["struct", "enum", "class", "actor", "extension"]
private let partProtocols: Set<String> = ["FlowPart", "PhrasingPart"]

/// The words after which the next `{` opens a block of the body around it, not a body: a type's scope too.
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
  enum Frame {
    case body(index: Int)
    case block
  }

  struct Pending {
    let body: (name: String, line: Int)?
    let depth: Int
    /// A `var` or `let`: its `{` opens a computed property only before its `=` and on its own line.
    let isProperty: Bool
    let line: Int
  }

  /// An open `(` or `[`: `call` for the `(` of a counted init, `label` the argument label before a `[`.
  struct Bracket {
    let id: Int
    let call: Int?
    let label: String?
  }

  let tokens: [Token]
  let builders: Set<String>
  private var bodies: [BodySize] = []
  private var calls: [ElementCall] = []
  private var callEnds: [Int: Int] = [:]
  private var brackets: [Bracket] = []
  private var openedBrackets = 0
  private var calledNext: Int?
  private var counts: [Int] = []
  private var frames: [Frame] = []
  private var pending: Pending?
  private var depth = 0
  /// A stored property's or a global's initializer: a body of its own with no `{`.
  private var initializer: (index: Int, frames: Int)?

  init(tokens: [Token], builders: Set<String>) {
    self.tokens = tokens
    self.builders = builders
  }

  consuming func finish() -> (sizes: [BodySize], calls: [ElementCall], callEnds: [Int: Int]) {
    (
      zip(bodies, counts).map { BodySize(name: $0.name, line: $0.line, elements: $1) }, calls,
      callEnds
    )
  }

  private mutating func open(_ token: Token, at index: Int) {
    let label =
      token.text == "[" && index >= 2 && tokens[index - 1].text == ":"
      ? tokens[index - 2].text : nil
    brackets.append(Bracket(id: openedBrackets, call: calledNext, label: label))
    openedBrackets += 1
    calledNext = nil
  }

  private mutating func close(at index: Int) {
    guard let bracket = brackets.popLast() else { return }
    if let call = bracket.call { callEnds[call] = index }
  }

  private mutating func call(_ token: Token, at index: Int, body: Int) {
    let enclosing = brackets.last(where: { $0.call != nil })?.call
    let parent = enclosing.flatMap { calls[$0].body == body ? $0 : nil }
    let top = brackets.last
    let isInChildren =
      top?.label == "children" && brackets.count >= 2 && parent != nil
      && brackets[brackets.count - 2].call == parent
    calls.append(
      ElementCall(
        name: token.text, line: token.line, body: body, parent: parent, container: top?.id,
        isInChildren: isInChildren, firstToken: index))
    calledNext = calls.count - 1
  }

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
        open(token, at: index)
      case ")", "]":
        depth -= 1
        close(at: index)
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
        call(token, at: index, body: body)
      }
    }
  }
}
