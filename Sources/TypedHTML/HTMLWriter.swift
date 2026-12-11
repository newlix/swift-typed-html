/// Decision 12. It renders a tree as a loop over its own stack, so nesting depth costs heap, not the thread's stack
/// (decision 31): an element writes its start tag at once and gives its children with `child`, and what it writes
/// after its first child waits on that stack behind them.
public struct HTMLWriter: ~Copyable, Sendable {
  private var bytes: [UInt8] = []
  private var stack: [Step] = []
  /// The stack's height when the step being run was taken off it: what the step gives above this waits there.
  private var deferredFrom = 0
  /// The elements and parts open around the step being run (decision 31's nesting cap).
  private var depth = 0
  private var root: (any Node)?

  enum Step {
    case node(any Node)
    case markup(StaticString)
    case endTag(StaticString)
    case partEnd
    case text(String)
    case attributeValue(String)
    case raw(String)
  }

  init() {}

  var string: String {
    String(decoding: bytes, as: UTF8.self)
  }

  fileprivate var isDeferring: Bool {
    stack.count > deferredFrom
  }

  mutating func run(_ root: any Node) {
    self.root = root
    stack.append(.node(root))
    while let step = stack.popLast() {
      deferredFrom = stack.count
      switch step {
      case .node(let node):
        node.render(into: &self)
        stack.reverseSuffix(from: deferredFrom)
      case .markup(let value): markup(value)
      case .endTag(let name):
        depth -= 1
        writeEndTag(name)
      case .partEnd: depth -= 1
      case .text(let value): text(value)
      case .attributeValue(let value): attributeValue(value)
      case .raw(let value): raw(value)
      }
    }
  }

  mutating func child(_ node: any Node) {
    stack.append(.node(node))
  }

  /// A part's content, a level of the nesting the cap counts.
  mutating func part(_ content: [any Node]) {
    guard !content.isEmpty else { return }
    for node in content {
      child(node)
    }
    stack.append(.partEnd)
    enterLevel(at: nil)
  }

  /// `site` is that of the element whose end tag waits; nil for a part, which records none and is met past the cap
  /// only inside a node of a site's own.
  private mutating func enterLevel(at site: CallSite?) {
    depth += 1
    guard depth > nestingLimit else { return }
    // The walker counts the same levels and names them; a node of a site's own that renders elements the walker
    // cannot see is the one way it may not trap.
    if let root {
      var walker = PageWalker()
      walker.run(root)
    }
    let message = "nested deeper than \(nestingLimit) elements and parts: \(nestingFix)"
    guard let site else { preconditionFailure(message) }
    site.fail(message)
  }

  mutating func text(_ value: String) {
    guard !isDeferring else { return stack.append(.text(value)) }
    for byte in value.utf8 {
      switch byte {
      case UInt8(ascii: "&"): bytes.append(contentsOf: "&amp;".utf8)
      case UInt8(ascii: "<"): bytes.append(contentsOf: "&lt;".utf8)
      case UInt8(ascii: ">"): bytes.append(contentsOf: "&gt;".utf8)
      default: bytes.append(byte)
      }
    }
  }

  mutating func attributeValue(_ value: String) {
    guard !isDeferring else { return stack.append(.attributeValue(value)) }
    for byte in value.utf8 {
      switch byte {
      case UInt8(ascii: "&"): bytes.append(contentsOf: "&amp;".utf8)
      case UInt8(ascii: "\""): bytes.append(contentsOf: "&quot;".utf8)
      default: bytes.append(byte)
      }
    }
  }

  mutating func markup(_ value: StaticString) {
    guard !isDeferring else { return stack.append(.markup(value)) }
    value.withUTF8Buffer { bytes.append(contentsOf: $0) }
  }

  mutating func raw(_ value: String) {
    guard !isDeferring else { return stack.append(.raw(value)) }
    bytes.append(contentsOf: value.utf8)
  }

  /// Unescaped: its element's init refused what would end the element (decision 29).
  mutating func rawText(_ value: String) {
    raw(value)
  }
}

extension HTMLWriter {
  mutating func startTag(_ name: StaticString) {
    markup("<")
    markup(name)
  }

  mutating func endTag(_ name: StaticString, at site: CallSite) {
    guard !isDeferring else {
      stack.append(.endTag(name))
      return enterLevel(at: site)
    }
    writeEndTag(name)
  }

  private mutating func writeEndTag(_ name: StaticString) {
    markup("</")
    markup(name)
    markup(">")
  }
}

/// Shared by render and the page check, so the check judges the attributes a render writes (decision 33). One
/// method per kind of value, so no overload is resolved.
protocol AttributeWriter: ~Copyable {
  mutating func attribute(_ name: StaticString, _ value: String?)
  mutating func boolean(_ name: StaticString, _ value: Bool)
  mutating func reference(_ name: StaticString, _ value: ID?)
  mutating func references(_ name: StaticString, _ values: [ID])
  mutating func dataAttribute(_ name: StaticString, _ value: String)
  /// Ids inside a value an `attribute` call already wrote (htmx's `#id`, SVG's `url(#id)`), for the page check alone.
  mutating func namedIDs(_ name: StaticString, _ ids: [ID])
}

extension HTMLWriter: AttributeWriter {
  mutating func attribute(_ name: StaticString, _ value: String?) {
    guard let value else { return }
    markup(" ")
    markup(name)
    markup("=\"")
    attributeValue(value)
    markup("\"")
  }

  mutating func boolean(_ name: StaticString, _ value: Bool) {
    guard value else { return }
    markup(" ")
    markup(name)
  }

  mutating func reference(_ name: StaticString, _ value: ID?) {
    attribute(name, value?.value)
  }

  mutating func references(_ name: StaticString, _ values: [ID]) {
    tokens(name, values.map(\.value))
  }

  mutating func dataAttribute(_ name: StaticString, _ value: String) {
    markup(" data-")
    markup(name)
    markup("=\"")
    attributeValue(value)
    markup("\"")
  }

  mutating func namedIDs(_ name: StaticString, _ ids: [ID]) {}
}

extension AttributeWriter where Self: ~Copyable {
  /// For an attribute whose absence means neither (`aria-expanded`, `translate`).
  mutating func keywordPair(_ name: StaticString, _ value: Bool?, on: String, off: String) {
    attribute(name, value.map { $0 ? on : off })
  }

  mutating func integer(_ name: StaticString, _ value: Int?) {
    attribute(name, value.map { String($0) })
  }

  mutating func keyword<Keyword: RawRepresentable<String>>(_ name: StaticString, _ value: Keyword?)
  {
    attribute(name, value?.rawValue)
  }

  mutating func keywords<Keyword: RawRepresentable<String>>(
    _ name: StaticString, _ values: [Keyword]
  ) {
    tokens(name, values.map(\.rawValue))
  }

  mutating func url(_ name: StaticString, _ value: URLValue?) {
    attribute(name, value?.value)
  }

  mutating func urls(_ name: StaticString, _ values: [URLValue]) {
    tokens(name, values.map(\.value))
  }

  mutating func classes(_ values: [Class]) {
    tokens("class", values.map(\.name))
  }

  mutating func tokens(_ name: StaticString, _ values: [String]) {
    guard !values.isEmpty else { return }
    attribute(name, values.joined(separator: " "))
  }
}

extension Array {
  /// What a step gave, in the order it gave it, to be taken off the stack first to last. A loop of swaps, as
  /// `self[start...].reverse()` measured slower in release (decision 31).
  mutating func reverseSuffix(from start: Int) {
    var low = start
    var high = count - 1
    while low < high {
      swapAt(low, high)
      low += 1
      high -= 1
    }
  }
}

/// Decision 31.
let nestingLimit = 128

let nestingFix = "a page nests tens of elements: build the deep levels as a list of siblings"
