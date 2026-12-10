/// An element's id, and the value an attribute that refers to an element takes (`Label(for:)`, `Input(form:)`), so the
/// reference and its target are spelled by one value: `static let email: ID = "email"`, `let row: ID = "row-\(job.id)"`.
/// Made from a literal, interpolated or not, so a `String` variable never stands where an id belongs.
public struct ID: Hashable, Sendable, ExpressibleByStringInterpolation {
  let value: String

  /// Traps on an empty id or one holding whitespace, which the specification refuses: the literal is the bug.
  public init(stringLiteral value: String) {
    precondition(
      !value.isEmpty && !value.utf8.contains(where: isASCIIWhitespace),
      "ID \"\(value)\": an id is one token, not empty and without whitespace; write it as one word such as \"email-field\""
    )
    self.value = value
  }

  public init(stringInterpolation: DefaultStringInterpolation) {
    self.init(stringLiteral: String(stringInterpolation: stringInterpolation))
  }
}

/// One class name. Made from a literal only, one class per value: `class: ["card", "wide"]`.
public struct Class: Hashable, Sendable, ExpressibleByStringLiteral {
  let value: String

  /// Traps on an empty class or one holding whitespace: the literal is the bug.
  public init(stringLiteral value: String) {
    precondition(
      !value.isEmpty && !value.utf8.contains(where: isASCIIWhitespace),
      "Class \"\(value)\": a Class is one class name; write each as its own value, as in [\"card\", \"wide\"]"
    )
    self.value = value
  }
}

/// A URL an attribute takes (`href`, `src`, `action`). A literal or a computed `String`; written escaped.
public struct URLValue: Hashable, Sendable, ExpressibleByStringLiteral {
  let value: String

  public init(_ value: String) {
    self.value = value
  }

  public init(stringLiteral value: String) {
    self.value = value
  }
}

/// An image's text alternative (decision 7): the text that stands for it, or `decorative` for an image that adds
/// nothing to the text around it, written `alt=""`.
public enum Alt: Hashable, Sendable {
  case text(String)
  case decorative

  var value: String {
    switch self {
    case .text(let text): text
    case .decorative: ""
    }
  }
}

private func isASCIIWhitespace(_ byte: UInt8) -> Bool {
  byte == 0x20 || byte == 0x09 || byte == 0x0A || byte == 0x0C || byte == 0x0D
}
