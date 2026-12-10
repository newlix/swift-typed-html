/// The UTF-8 bytes a render writes. Only TypedHTML's own types write to it, so nothing reaches the output unescaped
/// but through `Raw`.
public struct HTMLWriter: ~Copyable, Sendable {
  private var bytes: [UInt8] = []

  init() {}

  var string: String {
    String(decoding: bytes, as: UTF8.self)
  }

  /// Text content: `&`, `<` and `>` escaped.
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

  /// An attribute value, double-quoted: `&` and `"` escaped.
  mutating func attributeValue(_ value: String) {
    for byte in value.utf8 {
      switch byte {
      case UInt8(ascii: "&"): bytes.append(contentsOf: "&amp;".utf8)
      case UInt8(ascii: "\""): bytes.append(contentsOf: "&quot;".utf8)
      default: bytes.append(byte)
      }
    }
  }

  /// Markup TypedHTML itself spells (a tag, an attribute name), never a caller's value.
  mutating func markup(_ value: StaticString) {
    value.withUTF8Buffer { bytes.append(contentsOf: $0) }
  }

  /// A caller's markup, unescaped: `Raw`'s html (decision 10).
  mutating func raw(_ value: String) {
    bytes.append(contentsOf: value.utf8)
  }

  /// A raw text element's text (`script`, `style`), unescaped: its init has refused what would end the element
  /// (decision 29).
  mutating func rawText(_ value: String) {
    bytes.append(contentsOf: value.utf8)
  }
}

// What the generated elements write: one method per kind of value, so each call names its kind and no overload is
// resolved. An absent value (nil, false, an empty list) writes nothing.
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

/// What an element's attributes are written into: `HTMLWriter`, which writes them out, and the page check's
/// `ElementAttributes`, which reads them (decision 33), so the check judges the attributes a render writes.
protocol AttributeWriter: ~Copyable {
  mutating func attribute(_ name: StaticString, _ value: String?)
  /// The bare name when true, as the specification writes a boolean attribute.
  mutating func boolean(_ name: StaticString, _ value: Bool)
  mutating func reference(_ name: StaticString, _ value: ID?)
  mutating func references(_ name: StaticString, _ values: [ID])
  /// `data-<name>` (`DataAttribute`).
  mutating func dataAttribute(_ name: StaticString, _ value: String)
  /// The ids an attribute's value names inside its text (htmx's `#id`, SVG's `url(#id)`), already written by an
  /// `attribute` call: `HTMLWriter` writes nothing, the page check reads them as references.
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
  /// `"true"` or `"false"`, for an attribute whose absence means neither (`draggable`, `aria-expanded`).
  mutating func trueFalse(_ name: StaticString, _ value: Bool?) {
    attribute(name, value.map { $0 ? "true" : "false" })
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
    tokens("class", values.map(\.value))
  }

  mutating func tokens(_ name: StaticString, _ values: [String]) {
    guard !values.isEmpty else { return }
    attribute(name, values.joined(separator: " "))
  }
}
