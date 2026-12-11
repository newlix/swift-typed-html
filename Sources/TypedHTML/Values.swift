internal import AttributeRules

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

  /// Decision 48: traps as an element taking it does, the message after `name` (a kit's part and parameter, as
  /// "GlobalNav skipLabel"), at `fileID` and `line` (the site's, which the part passes on).
  public func check(named name: String, fileID: StaticString = #fileID, line: UInt = #line) {
    check(at: CallSite(fileID: fileID, line: line, naming: name))
  }

  func check(at site: CallSite) {
    if let refusal = idRefusal(value) {
      site.fail(refusal)
    }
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

  /// Decision 48: traps as an element taking it does, the message after `name` (a kit's part and parameter, as
  /// "GlobalNav skipLabel"), at `fileID` and `line` (the site's, which the part passes on).
  public func check(named name: String, fileID: StaticString = #fileID, line: UInt = #line) {
    check(at: CallSite(fileID: fileID, line: line, naming: name))
  }

  func check(at site: CallSite) {
    if let refusal = classRefusal(name) {
      site.fail(refusal)
    }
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
  /// Decision 48: traps as an element taking it does, the message after `name` (a kit's part and parameter, as
  /// "GlobalNav skipLabel"), at `fileID` and `line` (the site's, which the part passes on).
  public func check(named name: String, fileID: StaticString = #fileID, line: UInt = #line) {
    check(at: CallSite(fileID: fileID, line: line, naming: name))
  }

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
  let holdsBlankWords: Bool

  public init(stringLiteral text: String) {
    self.text = text
    holdsBlankWords = false
  }

  public init(stringInterpolation: StringInterpolation) {
    text = stringInterpolation.text
    holdsBlankWords = stringInterpolation.holdsBlankWords
  }

  @available(
    *, unavailable,
    message: "Words are a literal: write \"\\(text)\" for a String known never to be empty"
  )
  public init(_ text: String) {
    self.text = text
    holdsBlankWords = false
  }

  public struct StringInterpolation: StringInterpolationProtocol, Sendable {
    let text: String
    let holdsBlankWords: Bool

    public init(literalCapacity: Int, interpolationCount: Int) {
      text = ""
      holdsBlankWords = false
    }

    private init(text: String, holdsBlankWords: Bool) {
      self.text = text
      self.holdsBlankWords = holdsBlankWords
    }

    public mutating func appendLiteral(_ literal: String) {
      self = StringInterpolation(text: text + literal, holdsBlankWords: holdsBlankWords)
    }

    public mutating func appendInterpolation(_ words: Words) {
      self = StringInterpolation(
        text: text + words.text,
        holdsBlankWords: holdsBlankWords || words.holdsBlankWords || words.isBlank)
    }

    @available(
      *, unavailable, message: "an ID names an element, not words: write the words it stands for"
    )
    public mutating func appendInterpolation(_ id: ID) {}

    @available(*, unavailable, message: "a URLValue is no words: write the words its link shows")
    public mutating func appendInterpolation(_ url: URLValue) {}

    public mutating func appendInterpolation<Value: CustomStringConvertible>(_ value: Value) {
      self = StringInterpolation(
        text: text + value.description, holdsBlankWords: holdsBlankWords)
    }
  }

  public func render(into writer: inout HTMLWriter) {
    writer.text(text)
  }

  var isBlank: Bool {
    text.utf8.allSatisfy(isASCIIWhitespace)
  }

  /// Decision 48: traps as an element taking it does, the message after `name` (a kit's part and parameter, as
  /// "GlobalNav skipLabel"), at `fileID` and `line` (the site's, which the part passes on).
  public func check(named name: String, fileID: StaticString = #fileID, line: UInt = #line) {
    check(at: CallSite(fileID: fileID, line: line, naming: name))
  }

  func check(at site: CallSite) {
    site.require(
      !isBlank,
      "Words \(text.debugDescription) are empty or whitespace: words name something, so write them, or leave out the parameter or child they stand in"
    )
    site.require(
      !holdsBlankWords,
      "Words \(text.debugDescription) hold Words that are empty or whitespace: write those words, or leave them out of the interpolation"
    )
  }
}

extension DefaultStringInterpolation {
  @available(
    *, deprecated,
    message:
      "Words are not a String: give them where Words are taken, or interpolate them into Words (\"\\(words) - \\(other)\" as Words)"
  )
  public mutating func appendInterpolation(_ words: Words) {
    appendLiteral(words.text)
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

  /// Decision 48: traps as an element taking it does, the message after `name` (a kit's part and parameter, as
  /// "GlobalNav skipLabel"), at `fileID` and `line` (the site's, which the part passes on).
  public func check(named name: String, fileID: StaticString = #fileID, line: UInt = #line) {
    check(at: CallSite(fileID: fileID, line: line, naming: name))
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

  /// Decision 48: traps as an element taking it does, the message after `name` (a kit's part and parameter, as
  /// "GlobalNav skipLabel"), at `fileID` and `line` (the site's, which the part passes on).
  public func check(named name: String, fileID: StaticString = #fileID, line: UInt = #line) {
    check(at: CallSite(fileID: fileID, line: line, naming: name))
  }

  func check(at site: CallSite) {
    if case .text(let words) = self {
      words.check(at: site)
    }
  }
}
