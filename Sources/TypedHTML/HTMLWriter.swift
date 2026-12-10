/// Decision 12.
public struct HTMLWriter: ~Copyable, Sendable {
  private var bytes: [UInt8] = []

  init() {}

  var string: String {
    String(decoding: bytes, as: UTF8.self)
  }

  mutating func text(_ value: String) {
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
    for byte in value.utf8 {
      switch byte {
      case UInt8(ascii: "&"): bytes.append(contentsOf: "&amp;".utf8)
      case UInt8(ascii: "\""): bytes.append(contentsOf: "&quot;".utf8)
      default: bytes.append(byte)
      }
    }
  }

  mutating func markup(_ value: StaticString) {
    value.withUTF8Buffer { bytes.append(contentsOf: $0) }
  }

  mutating func raw(_ value: String) {
    bytes.append(contentsOf: value.utf8)
  }

  /// Unescaped: its element's init refused what would end the element (decision 29).
  mutating func rawText(_ value: String) {
    bytes.append(contentsOf: value.utf8)
  }
}

extension HTMLWriter {
  mutating func startTag(_ name: StaticString) {
    markup("<")
    markup(name)
  }

  mutating func endTag(_ name: StaticString) {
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
