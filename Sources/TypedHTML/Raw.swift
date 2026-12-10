/// Markup written as given, unescaped (decision 10): visible only to a file that writes `@_spi(Raw) import TypedHTML`,
/// and made with its reason, so each use is found by a search and explained where it stands.
@_spi(Raw)
public struct Raw: Phrasing, WalkedNode {
  let reason: String
  let html: String
  /// Where it was written (decision 32), which the page check names for an id its markup writes (decision 36).
  let site: CallSite

  public init(reason: String, html: String, fileID: StaticString = #fileID, line: UInt = #line) {
    self.reason = reason
    self.html = html
    self.site = CallSite(fileID: fileID, line: line)
  }

  public func render(into writer: inout HTMLWriter) {
    writer.raw(html)
  }

  /// Opaque to the rules but for the ids its markup writes (decision 36).
  func walk(_ walker: inout PageWalker) {
    walker.raw(ids: markupIDs(html), at: site)
  }
}

/// Traps on raw text that would end its element early or change how it is parsed (decision 29): in a `script`, an
/// ASCII case-insensitive `<!--`, `<script` or `</script`, which scripting.html's "Restrictions for contents of script
/// elements" says to escape; in a `style`, `</style`.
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

/// Whether `text` holds `lowercase`, a lowercase ASCII string, with its ASCII letters in either case.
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
