import Foundation

/// wai-aria-1.2.html, 6.2 "Value types" (decision 23).
enum ARIAKind: Equatable {
  case trueFalse
  /// A `Bool?`, as false and absent differ (`aria-expanded="false"` is a collapsed control).
  case trueFalseUndefined
  case tristate
  case idReference
  case idReferenceList
  case integer
  /// `String`, as decision 17 types every floating-point number.
  case number
  case string
  case words
  case token([String])
  case tokenList([String])
}

struct ARIAProperty {
  let name: String
  let kind: ARIAKind
}

/// Never empty (decision 42). accname-1.2.html's AriaLabel step takes
/// `aria-label` only when its value is "not the empty string, nor, when trimmed of whitespace, is not the empty
/// string"; wai-aria-1.2.html: user agents "MUST NOT expose the aria-roledescription property if ... The value of
/// aria-roledescription is empty or contains only whitespace characters".
let wordsProperties: Set<String> = ["aria-label", "aria-roledescription"]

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

/// Not `none`, `presentation`'s synonym: `.none` given where a `Role?` is taken is `Optional.none` (decision 26).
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

struct ARIAAllowance: Equatable {
  let allowsARIA: Bool
  let allowsRole: Bool
}

/// One row of html-aria.html's "Rules of ARIA attribute usage by HTML element" table: its id and its two cells'
/// text.
struct HTMLARIATableRow {
  let id: String
  let key: HTMLARIARowKey
  let implicitRole: String
  let rules: String

  /// What the row allows at all: "No role or aria-* attributes" first is the whole rule; later (`button`'s) it is a
  /// condition's.
  var allowance: ARIAAllowance {
    let none = rules.hasPrefix("No role or aria-* attributes")
    return ARIAAllowance(
      allowsARIA: !none && !rules.contains("No aria-* attributes."),
      allowsRole: !none
        && (rules.lowercased().contains("any role") || rules.contains("Roles:")
          || rules.contains("Role:") || rules.contains("following roles are allowed"))
    )
  }
}

/// What a row of html-aria.html's rules table is the rule for, which the page check reads it by.
enum HTMLARIARowKey: Equatable {
  /// The row of each named element: one, or `h1`–`h6`'s six.
  case elements([String])
  /// `input`'s row for one `type` keyword.
  case inputType(String)
  /// A row a condition on the element chooses over the element's own, read through the constant of this name.
  case variant(element: String, constant: String)
  /// A row of no element the page check walks, with the reason.
  case notWalked(reason: String)

  /// Whether it is a rule of `element`: what `ariaAllowance(for:rows:)` takes in.
  func isRule(of element: String) -> Bool {
    switch self {
    case .elements(let names): names.contains(element)
    case .inputType: element == "input"
    case .variant(let owner, _): owner == element
    case .notWalked: false
    }
  }
}

/// The rows a condition on an element chooses over its own: `PageRules` reads each through its constant.
let htmlARIAVariantRows: [String: (element: String, constant: String)] = [
  "el-a-no-href": ("a", "htmlARIAANoHrefRule"),
  "el-area-no-href": ("area", "htmlARIAAreaNoHrefRule"),
  "el-img-no-name": ("img", "htmlARIAImgNoNameRule"),
  "el-input-text-list": ("input", "htmlARIAInputTextListRule"),
  "el-select-multiple-or-size-greater-1": ("select", "htmlARIASelectMultipleRule"),
]

let htmlARIANotWalkedRows: [String: String] = [
  "el-autonomous-custom-element": "custom elements are not built",
  "el-form-associated-custom-element": "custom elements are not built",
  "el-param": "obsolete: no row of indices.html, so not built",
]

/// `el-` and an element of the index, `el-h1-h6`, `el-input-` and a type keyword, or a row of the two tables above;
/// any other id throws, as no rule would read its row.
func htmlARIARowKey(
  _ id: String, elements: Set<String>, inputTypes: [String]
) throws -> HTMLARIARowKey {
  if let variant = htmlARIAVariantRows[id] {
    return .variant(element: variant.element, constant: variant.constant)
  }
  if let reason = htmlARIANotWalkedRows[id] { return .notWalked(reason: reason) }
  if id == "el-h1-h6" { return .elements((1...6).map { "h\($0)" }) }
  guard id.hasPrefix("el-") else {
    throw SpecError(
      description:
        "spec: html-aria.html: row \(id) has no el- prefix, where an id is el- and an element or input type (el-\(id)) or a row of htmlARIAVariantRows or htmlARIANotWalkedRows: key it in Sources/generate/ARIA.swift"
    )
  }
  let name = String(id.dropFirst(3))
  if elements.contains(name) { return .elements([name]) }
  if name.hasPrefix("input-"), inputTypes.contains(String(name.dropFirst(6))) {
    return .inputType(String(name.dropFirst(6)))
  }
  throw SpecError(
    description:
      "spec: html-aria.html: row \(id) is no element of indices.html, no input type and no row of htmlARIAVariantRows or htmlARIANotWalkedRows: key it in Sources/generate/ARIA.swift"
  )
}

/// Each row keyed; throws on a row it cannot key, a variant row missing, or an input type with no row.
func htmlARIATableRows(
  in page: String, elements: Set<String>, inputTypes: [String]
) throws -> [HTMLARIATableRow] {
  guard let caption = page.range(of: "Rules of ARIA attribute usage by HTML element"),
    let end = page.range(of: "</table>", range: caption.upperBound..<page.endIndex)
  else { throw SpecError(description: "spec: html-aria.html has no rules table") }
  var rows: [HTMLARIATableRow] = []
  for row in page[caption.upperBound..<end.lowerBound].components(separatedBy: "<tr>").dropFirst() {
    guard let idStart = row.range(of: "<th id=\""),
      let idEnd = row.range(of: "\"", range: idStart.upperBound..<row.endIndex)
    else { continue }
    let id = String(row[idStart.upperBound..<idEnd.lowerBound])
    let cells = row.components(separatedBy: "<td>").dropFirst().map { Cell(html: $0).text }
    guard cells.count == 2 else {
      throw SpecError(description: "spec: html-aria.html: row \(id) has \(cells.count) cells")
    }
    rows.append(
      HTMLARIATableRow(
        id: id, key: try htmlARIARowKey(id, elements: elements, inputTypes: inputTypes),
        implicitRole: cells[0], rules: cells[1]))
  }
  let ids = Set(rows.map(\.id))
  for id in htmlARIAVariantRows.keys.sorted() where !ids.contains(id) {
    throw SpecError(
      description: "spec: html-aria.html has no row \(id): correct htmlARIAVariantRows")
  }
  for type in inputTypes where !rows.contains(where: { $0.key == .inputType(type) }) {
    throw SpecError(description: "spec: html-aria.html has no row for input type \(type)")
  }
  return rows
}

/// Over all the element's rows (`input`'s by type, `a` with and without `href`): a row's condition is a value set at
/// run time, so the element takes what any row allows, and the page check holds the rest (decision 25).
func ariaAllowance(for element: String, rows: [HTMLARIATableRow]) throws -> ARIAAllowance {
  let own = rows.filter { $0.key.isRule(of: element) }
  guard !own.isEmpty else {
    throw SpecError(description: "spec: html-aria.html has no row for \(element)")
  }
  return ARIAAllowance(
    allowsARIA: own.contains { $0.allowance.allowsARIA },
    allowsRole: own.contains { $0.allowance.allowsRole })
}

private struct Section {
  let id: String
  let classes: [String]
  let body: Substring
}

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

private func valueNames(in body: Substring) -> [String] {
  body.components(separatedBy: "<th class=\"value-name\" scope=\"row\">").dropFirst().compactMap {
    guard let end = $0.range(of: "</th>") else { return nil }
    let name = Cell(html: String($0[..<end.lowerBound])).text
    return name.contains("(default)") ? nil : name
  }
}
