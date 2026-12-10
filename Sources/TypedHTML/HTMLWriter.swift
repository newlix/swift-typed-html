/// The UTF-8 bytes a render writes. Only TypedHTML's own types write to it, so nothing reaches the output unescaped
/// but through `Raw`.
public struct HTMLWriter: ~Copyable {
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
}
