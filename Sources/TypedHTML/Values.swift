/// Checked where an element, `ARIA` or `Hx` takes it, not here: a literal's init cannot take its caller's line
/// (decision 32).
public struct ID: Hashable, Sendable, ExpressibleByStringInterpolation {
  let value: String

  public init(stringLiteral value: String) {
    self.value = value
  }

  /// Decision 39. Both parts are checked: an empty page id would make the suffix alone an id.
  public func extended(by suffix: ID, fileID: StaticString = #fileID, line: UInt = #line) -> ID {
    let site = CallSite(fileID: fileID, line: line)
    check(at: site)
    suffix.check(at: site)
    return ID(stringLiteral: value + suffix.value)
  }

  func check(at site: CallSite) {
    site.require(
      !value.isEmpty && !value.utf8.contains(where: isASCIIWhitespace),
      "ID \"\(value)\": an id is one token, not empty and without whitespace; write it as one word such as \"email-field\""
    )
  }

  public init(stringInterpolation: DefaultStringInterpolation) {
    self.init(stringLiteral: String(stringInterpolation: stringInterpolation))
  }
}

/// `name` is public, unlike `ID`'s value, so a kit can refuse a page's class in its own namespace (decision 39).
public struct Class: Hashable, Sendable, ExpressibleByStringLiteral {
  public let name: String

  public init(stringLiteral name: String) {
    self.name = name
  }

  func check(at site: CallSite) {
    site.require(
      !name.isEmpty && !name.utf8.contains(where: isASCIIWhitespace),
      "Class \"\(name)\": a Class is one class name; write each as its own value, as in [\"card\", \"wide\"]"
    )
  }
}

/// Decision 19.
public struct LanguageTag: Hashable, Sendable, ExpressibleByStringInterpolation {
  let value: String

  public init(stringLiteral value: String) {
    self.value = value
  }

  public init(stringInterpolation: DefaultStringInterpolation) {
    self.init(stringLiteral: String(stringInterpolation: stringInterpolation))
  }

  /// RFC 5646's well-formed syntax, not its registry; `x` and `i` begin a private-use or grandfathered tag.
  func check(at site: CallSite) {
    let subtags = value.utf8.split(separator: 0x2D, omittingEmptySubsequences: false)
    let first = subtags[0]
    site.require(
      subtags.allSatisfy { (1...8).contains($0.count) && $0.allSatisfy(isASCIIAlphanumeric) }
        && first.allSatisfy(isASCIILetter)
        && (first.count >= 2
          || ["x", "i", "X", "I"].contains(String(decoding: first, as: UTF8.self))),
      #"LanguageTag "\#(value)": a language tag is BCP 47's: subtags of 1 to 8 ASCII letters or digits joined by "-", the first of letters, such as "en" or "zh-Hant-TW""#
    )
  }
}

/// Text a name requires (decision 42).
public struct Words: Phrasing, Hashable, ExpressibleByStringInterpolation {
  let text: String

  public init(stringLiteral text: String) {
    self.text = text
  }

  public init(stringInterpolation: DefaultStringInterpolation) {
    self.init(stringLiteral: String(stringInterpolation: stringInterpolation))
  }

  @available(
    *, unavailable,
    message: "Words are a literal: write \"\\(text)\" for a String known never to be empty"
  )
  public init(_ text: String) {
    self.text = text
  }

  public func render(into writer: inout HTMLWriter) {
    writer.text(text)
  }

  func check(at site: CallSite) {
    site.require(
      text.utf8.contains { !isASCIIWhitespace($0) },
      "Words \(text.debugDescription) are empty or whitespace: words name something, so write them, or leave out the parameter or child they stand in"
    )
  }
}

/// Decision 43; form-control-infrastructure.html refuses `isindex`.
public struct FormName: Hashable, Sendable, ExpressibleByStringInterpolation {
  let value: String

  public init(stringLiteral value: String) {
    self.value = value
  }

  public init(stringInterpolation: DefaultStringInterpolation) {
    self.init(stringLiteral: String(stringInterpolation: stringInterpolation))
  }

  public init(_ id: ID) {
    value = id.value
  }

  @available(
    *, unavailable,
    message:
      "a FormName is a literal: write \"\\(text)\", or FormName(id) for the name an ID spells"
  )
  public init(_ text: String) {
    value = text
  }

  func check(at site: CallSite) {
    site.require(
      !value.isEmpty && value != "isindex",
      "FormName \(value.debugDescription): a form control's name is not empty and not isindex; write the name its form submits, such as \"email\""
    )
  }
}

public struct URLValue: Hashable, Sendable, ExpressibleByStringLiteral {
  let value: String

  public init(_ value: String) {
    self.value = value
  }

  public init(stringLiteral value: String) {
    self.value = value
  }
}

public enum Alt: Hashable, Sendable {
  case text(Words)
  case decorative

  var value: String {
    switch self {
    case .text(let words): words.text
    case .decorative: ""
    }
  }

  func check(at site: CallSite) {
    if case .text(let words) = self {
      words.check(at: site)
    }
  }
}

/// infra's ASCII whitespace.
func isASCIIWhitespace(_ byte: UInt8) -> Bool {
  byte == 0x20 || byte == 0x09 || byte == 0x0A || byte == 0x0C || byte == 0x0D
}

func isASCIIUpper(_ byte: UInt8) -> Bool {
  byte >= 0x41 && byte <= 0x5A
}

func isASCIILower(_ byte: UInt8) -> Bool {
  byte >= 0x61 && byte <= 0x7A
}

func isASCIILetter(_ byte: UInt8) -> Bool {
  isASCIIUpper(byte) || isASCIILower(byte)
}

func isASCIIDigit(_ byte: UInt8) -> Bool {
  byte >= 0x30 && byte <= 0x39
}

func isASCIIAlphanumeric(_ byte: UInt8) -> Bool {
  isASCIILetter(byte) || isASCIIDigit(byte)
}

func asciiLowercased(_ byte: UInt8) -> UInt8 {
  isASCIIUpper(byte) ? byte + 0x20 : byte
}
