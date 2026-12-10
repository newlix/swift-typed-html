import Foundation

/// A cell of one of the index's tables: its markup, read for the `<code>` names it lists and for its text.
struct Cell {
  let html: String

  /// The text with tags removed, entities decoded and whitespace collapsed.
  var text: String {
    var result = ""
    var inTag = false
    for character in html {
      switch character {
      case "<": inTag = true
      case ">": inTag = false
      default: if !inTag { result.append(character) }
      }
    }
    let decoded =
      result
      .replacingOccurrences(of: "&lt;", with: "<")
      .replacingOccurrences(of: "&gt;", with: ">")
      .replacingOccurrences(of: "&quot;", with: "\"")
      .replacingOccurrences(of: "&amp;", with: "&")
    return decoded.split(whereSeparator: \.isWhitespace).joined(separator: " ")
  }

  /// The text of each `<code>` element, in order: the element or attribute names the cell lists.
  var codes: [String] {
    html.components(separatedBy: "<code").dropFirst().compactMap { piece in
      guard let end = piece.range(of: "</code>") else { return nil }
      return Cell(html: "<code" + piece[..<end.lowerBound]).text
    }
  }

  /// The `;`-separated items of the text, each trimmed. A trailing `*` marks a note in the specification, often a
  /// condition (`link` is phrasing* : only in the body).
  var items: [String] {
    text.split(separator: ";").map { $0.trimmingCharacters(in: .whitespaces) }.filter {
      !$0.isEmpty
    }
  }
}

/// The pinned pages are not shaped as the generator reads them.
struct SpecError: Error, CustomStringConvertible {
  let description: String
}

/// The rows of the table whose caption starts with `caption`, each a list of its `th` and `td` cells; the header row is
/// left out.
func tableRows(captioned caption: String, in page: String) throws -> [[Cell]] {
  guard let start = page.range(of: "<caption>" + caption),
    let end = page.range(of: "</table>", range: start.upperBound..<page.endIndex)
  else { throw SpecError(description: "spec: no table captioned \"\(caption)\"") }
  let table = page[start.upperBound..<end.lowerBound]
  guard let body = table.range(of: "<tbody>") else {
    throw SpecError(description: "spec: table \"\(caption)\" has no tbody")
  }
  return table[body.upperBound...].components(separatedBy: "<tr>").dropFirst().map { row in
    row.replacingOccurrences(of: "<td>", with: "<th>").components(separatedBy: "<th>").dropFirst()
      .map {
        Cell(html: $0)
      }
  }
}
