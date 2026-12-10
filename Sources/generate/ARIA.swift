import Foundation

/// What a WAI-ARIA state's or property's value is, read from its "Value:" row (wai-aria-1.2.html, 6.2 "Value types").
/// A value marked "(default)" is absence, so it is no case of an enum and no value of a type (decision 23).
enum ARIAKind: Equatable {
  /// `true/false`, default false: a `Bool` whose false writes nothing.
  case trueFalse
  /// `true/false/undefined`: a `Bool?`, as false and absent differ (`aria-expanded="false"` is a collapsed control).
  case trueFalseUndefined
  /// `tristate`: false, mixed, true, undefined.
  case tristate
  case idReference
  case idReferenceList
  case integer
  /// A number: `String`, as decision 17 types every floating-point number.
  case number
  case string
  /// A string that names, so is never empty: `Words` (decision 42).
  case words
  case token([String])
  case tokenList([String])
}

struct ARIAProperty {
  /// The attribute's name (`aria-label`).
  let name: String
  let kind: ARIAKind
}

/// The string properties that name, so are `Words` (decision 42). accname-1.2.html's AriaLabel step takes
/// `aria-label` only when its value is "not the empty string, nor, when trimmed of whitespace, is not the empty
/// string"; wai-aria-1.2.html: user agents "MUST NOT expose the aria-roledescription property if ... The value of
/// aria-roledescription is empty or contains only whitespace characters".
let wordsProperties: Set<String> = ["aria-label", "aria-roledescription"]

/// The states and properties of the pinned WAI-ARIA 1.2, in its order, but the deprecated ones (`aria-grabbed`,
/// `aria-dropeffect`, "[Deprecated in ARIA 1.1]").
func ariaProperties(in page: String) throws -> [ARIAProperty] {
  var properties: [ARIAProperty] = []
  for section in sections(classes: ["state", "property"], in: page) {
    if section.classes.contains("deprecated") { continue }
    guard let value = section.body.range(of: "-value-head\" scope=\"row\">Value:</th>"),
      let cellEnd = section.body.range(of: "</td>", range: value.upperBound..<section.body.endIndex)
    else {
      throw SpecError(description: "spec: wai-aria-1.2.html: \(section.id) has no Value row")
    }
    let type = Cell(html: String(section.body[value.upperBound..<cellEnd.lowerBound])).text
    let values = valueNames(in: section.body)
    let kind: ARIAKind
    switch type {
    case "true/false": kind = .trueFalse
    case "true/false/undefined": kind = .trueFalseUndefined
    case "tristate": kind = .tristate
    case "ID reference": kind = .idReference
    case "ID reference list": kind = .idReferenceList
    case "integer": kind = .integer
    case "number": kind = .number
    case "string": kind = wordsProperties.contains(section.id) ? .words : .string
    case "token": kind = .token(values)
    case "token list": kind = .tokenList(values)
    default:
      throw SpecError(
        description: "spec: wai-aria-1.2.html: \(section.id)'s value type \"\(type)\"")
    }
    properties.append(ARIAProperty(name: section.id, kind: kind))
  }
  guard properties.contains(where: { $0.name == "aria-label" }) else {
    throw SpecError(description: "spec: wai-aria-1.2.html: no aria-label section")
  }
  return properties
}

/// The roles of the pinned WAI-ARIA 1.2 an author may write, in its order: not abstract ("Is Abstract: True"), not
/// deprecated (`directory`), and not `none`, `presentation`'s synonym ("none ... See synonym presentation"), which no
/// Swift case can be named, as `.none` given where a `Role?` is taken is `Optional.none` (decision 26).
func ariaRoles(in page: String) throws -> [String] {
  var roles: [String] = []
  for section in sections(classes: ["role"], in: page) {
    if section.body.contains("class=\"role-abstract\">True<") { continue }
    if section.body.prefix(800).contains("[Deprecated in ARIA") { continue }
    if section.id == "none" { continue }
    roles.append(section.id)
  }
  guard roles.contains("button"), roles.contains("presentation") else {
    throw SpecError(description: "spec: wai-aria-1.2.html: no role sections")
  }
  return roles
}

/// What ARIA in HTML's document conformance table ("Rules of ARIA attribute usage by HTML element") allows an element:
/// any `aria-*` attribute, and a `role` other than its implicit one.
struct ARIAAllowance: Equatable {
  let aria: Bool
  let role: Bool
}

/// The table's rows by their id (`el-a`, `el-a-no-href`, `el-input-checkbox`), each read for what it allows.
func ariaAllowances(in page: String) throws -> [(id: String, allowance: ARIAAllowance)] {
  guard let caption = page.range(of: "Rules of ARIA attribute usage by HTML element"),
    let end = page.range(of: "</table>", range: caption.upperBound..<page.endIndex)
  else { throw SpecError(description: "spec: html-aria.html has no rules table") }
  var rows: [(id: String, allowance: ARIAAllowance)] = []
  for row in page[caption.upperBound..<end.lowerBound].components(separatedBy: "<tr>").dropFirst() {
    guard let idStart = row.range(of: "<th id=\""),
      let idEnd = row.range(of: "\"", range: idStart.upperBound..<row.endIndex)
    else { continue }
    let id = String(row[idStart.upperBound..<idEnd.lowerBound])
    guard let rules = row.components(separatedBy: "<td>").last else { continue }
    let text = Cell(html: rules).text
    let lowered = text.lowercased()
    // "No role or aria-* attributes" first is the whole rule; later (`button`'s) it is a condition's.
    let none = text.hasPrefix("No role or aria-* attributes")
    let aria = !none && !text.contains("No aria-* attributes.")
    let role =
      !none
      && (lowered.contains("any role") || text.contains("Roles:") || text.contains("Role:")
        || text.contains("following roles are allowed"))
    rows.append((id: id, allowance: ARIAAllowance(aria: aria, role: role)))
  }
  return rows
}

/// What the table allows an element over all its rows (`input`'s by type, `a` with and without `href`): a row's
/// condition is a value set at run time, so the element takes what any row allows, and the page check holds the rest
/// (decision 25).
func ariaAllowance(
  for element: String, rows: [(id: String, allowance: ARIAAllowance)]
) throws -> ARIAAllowance {
  let headings: Set<String> = ["h1", "h2", "h3", "h4", "h5", "h6"]
  let own = rows.filter { row in
    if headings.contains(element) { return row.id == "el-h1-h6" }
    return (row.id == "el-" + element || row.id.hasPrefix("el-" + element + "-"))
      && !notElementRows.contains(row.id)
  }
  guard !own.isEmpty else {
    throw SpecError(description: "spec: html-aria.html has no row for \(element)")
  }
  return ARIAAllowance(
    aria: own.contains { $0.allowance.aria }, role: own.contains { $0.allowance.role })
}

/// Rows whose id starts with an element's (`el-form-`) but which are about another kind of element.
private let notElementRows: Set<String> = ["el-form-associated-custom-element"]

private struct Section {
  let id: String
  let classes: [String]
  let body: Substring
}

/// The `<section class="… " id="…">` elements whose first class is one of `classes`.
private func sections(classes wanted: Set<String>, in page: String) -> [Section] {
  var found: [Section] = []
  var rest = page[...]
  while let start = rest.range(of: "<section class=\"") {
    rest = rest[start.upperBound...]
    guard let classEnd = rest.firstIndex(of: "\"") else { break }
    let classes = rest[..<classEnd].split(separator: " ").map(String.init)
    guard let first = classes.first, wanted.contains(first),
      let idStart = rest.range(of: "id=\""),
      idStart.lowerBound < (rest.firstIndex(of: ">") ?? rest.endIndex),
      let idEnd = rest[idStart.upperBound...].firstIndex(of: "\""),
      let end = rest.range(of: "</section>")
    else { continue }
    found.append(
      Section(
        id: String(rest[idStart.upperBound..<idEnd]), classes: classes,
        body: rest[idEnd..<end.lowerBound]))
    rest = rest[end.upperBound...]
  }
  return found
}

/// The values a token's "Values:" table lists, without the one marked "(default)".
private func valueNames(in body: Substring) -> [String] {
  body.components(separatedBy: "<th class=\"value-name\" scope=\"row\">").dropFirst().compactMap {
    guard let end = $0.range(of: "</th>") else { return nil }
    let name = Cell(html: String($0[..<end.lowerBound])).text
    return name.contains("(default)") ? nil : name
  }
}
