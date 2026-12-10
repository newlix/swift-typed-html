// The ids `Raw`'s markup writes, for the page check (decision 36): a reference to one of them is found, and one
// written beside a typed element's is refused. An approximation of parsing.html's tokenizer, enough for the id of a
// start tag: comments, doctypes and end tags are skipped; an attribute's value is double-quoted, single-quoted or
// unquoted; the text of `script`, `style`, `textarea`, `title` and the other raw text elements is not markup; what a
// `template` holds is a fragment of its own, so its ids are not the page's. Character references in a value are
// decoded but for the named ones beyond `&amp;`, `&lt;`, `&gt;`, `&quot;` and `&apos;`, kept as written.

/// Each start tag's first `id` attribute, in the order written, but the empty ones.
func markupIDs(_ html: String) -> [String] {
  let bytes = Array(html.utf8)
  var ids: [String] = []
  var position = 0
  var templateDepth = 0
  func at(_ offset: Int) -> UInt8? {
    position + offset < bytes.count ? bytes[position + offset] : nil
  }
  func starts(_ text: String, caseInsensitive: Bool = false) -> Bool {
    text.utf8.enumerated().allSatisfy { offset, byte in
      guard let found = at(offset) else { return false }
      return caseInsensitive ? asciiLowercased(found) == byte : found == byte
    }
  }
  func skip(past text: String, caseInsensitive: Bool = false) {
    while position < bytes.count && !starts(text, caseInsensitive: caseInsensitive) {
      position += 1
    }
    position = min(bytes.count, position + text.utf8.count)
  }
  func word(until stop: (UInt8) -> Bool) -> [UInt8] {
    let start = position
    while let byte = at(0), !stop(byte) { position += 1 }
    return Array(bytes[start..<position])
  }
  func skipSpace() {
    while let byte = at(0), isHTMLSpace(byte) { position += 1 }
  }
  while position < bytes.count {
    guard bytes[position] == UInt8(ascii: "<") else {
      position += 1
      continue
    }
    if starts("<!--") {
      position += 4
      // "<!-->" and "<!--->" end where they start (parsing.html, abrupt-closing-of-empty-comment).
      if starts(">") || starts("->") {
        skip(past: ">")
      } else {
        skip(past: "-->")
      }
    } else if starts("<![CDATA[") {
      skip(past: "]]>")
    } else if starts("<!") || starts("<?") {
      skip(past: ">")
    } else if starts("</") {
      position += 2
      let name = word(until: {
        isHTMLSpace($0) || $0 == UInt8(ascii: ">") || $0 == UInt8(ascii: "/")
      })
      if asciiLowercasedString(name) == "template" { templateDepth = max(0, templateDepth - 1) }
      skip(past: ">")
    } else if let next = at(1), isASCIILetter(next) {
      position += 1
      let name = asciiLowercasedString(
        word(until: { isHTMLSpace($0) || $0 == UInt8(ascii: ">") || $0 == UInt8(ascii: "/") }))
      var id: String?
      while let byte = at(0), byte != UInt8(ascii: ">") {
        if isHTMLSpace(byte) || byte == UInt8(ascii: "/") {
          position += 1
          continue
        }
        // A name's first byte may be "=" (parsing.html, unexpected-equals-sign-before-attribute-name).
        let first = bytes[position]
        position += 1
        let attribute =
          [first] + word(until: { isHTMLSpace($0) || [0x2F, 0x3E, 0x3D].contains($0) })
        skipSpace()
        var value: [UInt8] = []
        if at(0) == UInt8(ascii: "=") {
          position += 1
          skipSpace()
          if let quote = at(0), quote == UInt8(ascii: "\"") || quote == UInt8(ascii: "'") {
            position += 1
            value = word(until: { $0 == quote })
            position += 1
          } else {
            value = word(until: { isHTMLSpace($0) || $0 == UInt8(ascii: ">") })
          }
        }
        if id == nil && asciiLowercasedString(attribute) == "id" {
          id = decodedCharacterReferences(String(decoding: value, as: UTF8.self))
        }
      }
      position += 1
      if let id, !id.isEmpty, templateDepth == 0 {
        ids.append(id)
      }
      if name == "template" {
        templateDepth += 1
      } else if name == "plaintext" {
        position = bytes.count
      } else if rawTextElements.contains(name) {
        skip(past: "</" + name, caseInsensitive: true)
      }
    } else {
      position += 1
    }
  }
  return ids
}

/// syntax.html's raw text and escapable raw text elements, and those whose text the parser reads as text
/// (`iframe`, `noembed`, `noframes`, `xmp`): no tag inside them is markup.
private let rawTextElements: Set<String> = [
  "script", "style", "textarea", "title", "iframe", "noembed", "noframes", "xmp",
]

private func isHTMLSpace(_ byte: UInt8) -> Bool {
  byte == 0x20 || byte == 0x09 || byte == 0x0A || byte == 0x0C || byte == 0x0D
}

private func isASCIILetter(_ byte: UInt8) -> Bool {
  (byte | 0x20) >= 0x61 && (byte | 0x20) <= 0x7A
}

func asciiLowercased(_ byte: UInt8) -> UInt8 {
  byte >= 0x41 && byte <= 0x5A ? byte + 0x20 : byte
}

private func asciiLowercasedString(_ bytes: [UInt8]) -> String {
  String(decoding: bytes.map(asciiLowercased), as: UTF8.self)
}

/// `value` with its numeric character references and `&amp;`, `&lt;`, `&gt;`, `&quot;`, `&apos;` decoded.
private func decodedCharacterReferences(_ value: String) -> String {
  guard value.contains("&") else { return value }
  let named = ["amp": "&", "lt": "<", "gt": ">", "quot": "\"", "apos": "'"]
  var out = ""
  var rest = Substring(value)
  while let ampersand = rest.firstIndex(of: "&") {
    out += rest[..<ampersand]
    let afterAmpersand = rest[rest.index(after: ampersand)...]
    guard let semicolon = afterAmpersand.firstIndex(of: ";") else {
      out += "&"
      rest = afterAmpersand
      continue
    }
    let reference = afterAmpersand[..<semicolon]
    let scalar: Unicode.Scalar? =
      reference.hasPrefix("#x") || reference.hasPrefix("#X")
      ? UInt32(reference.dropFirst(2), radix: 16).flatMap(Unicode.Scalar.init)
      : reference.hasPrefix("#") ? UInt32(reference.dropFirst()).flatMap(Unicode.Scalar.init) : nil
    if let scalar {
      out.unicodeScalars.append(scalar)
    } else if let character = named[String(reference)] {
      out += character
    } else {
      out += "&" + reference + ";"
    }
    rest = afterAmpersand[afterAmpersand.index(after: semicolon)...]
  }
  return out + rest
}
