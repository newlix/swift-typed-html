/// An element's id, and the value an attribute that refers to an element takes (`Label(for:)`, `Input(form:)`), so the
/// reference and its target are spelled by one value: `static let email: ID = "email"`, `let row: ID = "row-\(job.id)"`.
/// Made from a literal, interpolated or not, so a `String` variable never stands where an id belongs. An empty id or
/// one holding whitespace, which the specification refuses, traps where an element, `ARIA` or `Hx` takes it, naming
/// that line (decision 32): a literal's init cannot take its caller's line.
public struct ID: Hashable, Sendable, ExpressibleByStringInterpolation {
  let value: String

  public init(stringLiteral value: String) {
    self.value = value
  }

  /// This id followed by `suffix`: the id a kit derives from a page's (`email` to `email-error`), so the kit never
  /// reads the page's text and the result is an `ID` too (decision 39). Traps, naming the caller's line (32), when this
  /// id or the suffix is not one token: an empty page's id would otherwise make the suffix alone an id.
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

/// One class name. Made from a literal only, one class per value: `class: ["card", "wide"]`. An empty class or one
/// holding whitespace traps where an element takes it, naming that line (decision 32). Its `name` is readable, so a
/// kit can refuse a page's class in the kit's own namespace (decision 39).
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

/// A language, BCP 47's tag, which `lang` takes (`Document(lang: "en")`, `Span(lang: "zh-Hant-\(region)")`). Made from a
/// literal, interpolated or not, as `ID` is. A tag BCP 47's syntax refuses traps where an element takes it, naming
/// that line (decisions 19 and 32): empty, holding whitespace or `_` (`en_US`), a subtag longer than 8. HTML's
/// `lang=""`, a language unknown, is not written: no site needs it, and on `Document` WCAG 2's 3.1.1 refuses it.
public struct LanguageTag: Hashable, Sendable, ExpressibleByStringInterpolation {
  let value: String

  public init(stringLiteral value: String) {
    self.value = value
  }

  public init(stringInterpolation: DefaultStringInterpolation) {
    self.init(stringLiteral: String(stringInterpolation: stringInterpolation))
  }

  /// RFC 5646's well-formed shape, short of its registry: subtags of 1 to 8 ASCII letters and digits joined by `-`,
  /// the first letters alone, 2 to 8 of them or the `x` and `i` of a private or grandfathered tag.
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

private func isASCIILetter(_ byte: UInt8) -> Bool {
  (byte >= 0x41 && byte <= 0x5A) || (byte >= 0x61 && byte <= 0x7A)
}

private func isASCIIAlphanumeric(_ byte: UInt8) -> Bool {
  isASCIILetter(byte) || (byte >= 0x30 && byte <= 0x39)
}
