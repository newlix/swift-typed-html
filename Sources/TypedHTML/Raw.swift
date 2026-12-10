/// `reason` is never read: it explains each use where it stands (decision 10).
@_spi(Raw)
public struct Raw: Phrasing, WalkedNode {
  let reason: String
  let html: String
  let site: CallSite

  public init(reason: String, html: String, fileID: StaticString = #fileID, line: UInt = #line) {
    self.reason = reason
    self.html = html
    self.site = CallSite(fileID: fileID, line: line)
  }

  public func render(into writer: inout HTMLWriter) {
    writer.raw(html)
  }

  func walk(_ walker: inout PageWalker) {
    walker.raw(ids: markupIDs(html), at: site)
  }
}

/// scripting.html's "Restrictions for contents of script elements" (decision 29).
func checkRawText(_ text: String, element: StaticString, at site: CallSite) {
  if element.description == "script" {
    for sequence in ["<!--", "<script", "</script"] {
      site.require(
        !containsIgnoringASCIICase(text, sequence),
        "InlineScript source holds \"\(sequence)\", which ends or changes the script element: write its \"<\" as \\x3C in a string (\\u003C in JSON)"
      )
    }
  } else {
    site.require(
      !containsIgnoringASCIICase(text, "</style"),
      "Style source holds \"</style\", which ends the element: write its \"<\" as \\3C in CSS")
  }
}

private func containsIgnoringASCIICase(_ text: String, _ lowercase: String) -> Bool {
  let bytes = Array(text.utf8)
  let needle = Array(lowercase.utf8)
  guard bytes.count >= needle.count else { return false }
  return (0...(bytes.count - needle.count)).contains { start in
    needle.indices.allSatisfy { offset in
      let byte = bytes[start + offset]
      return (byte >= 0x41 && byte <= 0x5A ? byte + 0x20 : byte) == needle[offset]
    }
  }
}
