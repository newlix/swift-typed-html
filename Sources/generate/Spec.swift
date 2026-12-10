import Foundation

/// What an attribute's value is, read from the attributes table's Value column (decision 6).
enum ValueKind: Equatable {
  case text
  case boolean
  case integer
  case url
  case urls
  case id
  case ids
  case classes
  case keyword([String])
  case keywords([String])
}

struct AttributeRow {
  let name: String
  let elements: [String]
  let global: Bool
  let value: String
  let kind: ValueKind
}

/// What an element's children are, read from the elements table's Children column.
enum Children: Equatable {
  case flow
  case phrasing
  case text
  case nothing
  case transparent
}

struct Attribute {
  let name: String
  let kind: ValueKind
  let required: Bool
  /// The enum's name this attribute's row suggests, for a keyword kind; rows with one keyword list share the shortest.
  let enumName: String
}

struct Element {
  let name: String
  let description: String
  let categories: Set<String>
  let children: Children
  let attributes: [Attribute]
  /// A global attribute this element gives its own value set (`bdo`'s `dir`: `ltr` or `rtl`).
  let globalOverrides: [String: Attribute]
}

/// An element the generator leaves out, and why.
struct Skipped {
  let name: String
  let reason: String
}

/// The tables the index gives, read into elements this stage builds and the ones it leaves out.
struct Spec {
  var elements: [Element] = []
  var structural: [String] = []
  var unmapped: [Skipped] = []
  /// Attributes whose value the generator types as `String` because its keyword list is open.
  var openKeywordLists: [String] = []
  var attributeRows: [AttributeRow] = []
  /// Attributes the elements table lists with no row of the attributes table for that element: typed `String`.
  var rowless: [String] = []

  init(indices page: String, input inputPage: String) throws {
    let inputTypes = try inputTypeKeywords(in: inputPage)
    attributeRows = try tableRows(captioned: "List of attributes", in: page).map {
      Self.attributeRow($0, inputTypes: inputTypes)
    }
    let elementRows = try tableRows(captioned: "List of elements", in: page)
    let phrasingNames = Set(
      elementRows.filter { $0[2].items.contains("phrasing") }.flatMap { $0[0].codes })
    for row in elementRows {
      let names = row[0].codes
      guard !names.isEmpty else {
        unmapped.append(Skipped(name: row[0].text, reason: "the row names no element"))
        continue
      }
      for name in names {
        classify(name: name, row: row, phrasingNames: phrasingNames)
      }
    }
    let built = Set(elements.map(\.name))
    for row in attributeRows where row.value.hasPrefix("\"") && row.kind == .text {
      let users = row.elements.filter(built.contains)
      if !users.isEmpty {
        openKeywordLists.append("\(row.name) (\(users.joined(separator: ", ")))")
      }
    }
  }

  private mutating func classify(name: String, row: [Cell], phrasingNames: Set<String>) {
    if let reason = handSkipped[name] {
      unmapped.append(Skipped(name: name, reason: reason))
      return
    }
    // A starred category holds only under a condition (`link` is phrasing only in the body) and is not typed; the
    // transparent `a`, `ins` and `del` (phrasing*) are decision 4's two types each.
    let categories = Set(row[2].items).intersection(["flow", "phrasing", "metadata"])
    let childCodes = Set(row[4].codes)
    // A phrasing element named beside phrasing or transparent children (`map`'s `area`) is phrasing content already.
    let childItems = row[4].items.map { $0.hasSuffix("*") ? String($0.dropLast()) : $0 }.filter {
      !(childCodes.contains($0) && phrasingNames.contains($0))
    }
    let elementKinds = childItems.filter { childCodes.contains($0) || $0.hasSuffix("elements") }
    // An element of no category stands only where its parent names it (`li`, `td`), as one that takes named element
    // kinds names them (`ul`, `table`): both are decision 3's fields, not built this stage.
    if categories.isEmpty || !elementKinds.isEmpty {
      structural.append(name)
      return
    }
    let children: Children
    switch childItems {
    case ["flow"]: children = .flow
    case ["phrasing"]: children = .phrasing
    case ["text"]: children = .text
    case ["empty"]: children = .nothing
    case ["transparent"]: children = .transparent
    default:
      unmapped.append(Skipped(name: name, reason: "children \"\(row[4].text)\" map to no category"))
      return
    }
    var attributes: [Attribute] = []
    for attribute in row[5].codes {
      let required = requiredAttributes.contains { $0.element == name && $0.attribute == attribute }
      guard
        let found = attributeRows.first(where: {
          $0.name == attribute && $0.elements.contains(name)
        })
      else {
        rowless.append("\(name)'s \(attribute)")
        attributes.append(Attribute(name: attribute, kind: .text, required: required, enumName: ""))
        continue
      }
      attributes.append(
        Attribute(
          name: attribute, kind: found.kind, required: required, enumName: enumName(for: found)))
    }
    var overrides: [String: Attribute] = [:]
    for global in globalAttributes {
      if let own = attributeRows.first(where: {
        $0.name == global.name && $0.elements.contains(name)
      }),
        own.kind != globalAttribute(global.name).kind
      {
        overrides[global.name] = Attribute(
          name: global.name, kind: own.kind, required: false, enumName: enumName(for: own))
      }
    }
    elements.append(
      Element(
        name: name, description: row[1].text, categories: categories, children: children,
        attributes: attributes, globalOverrides: overrides))
  }

  /// A typed global attribute: its kind the hand table's, or else the attributes table's global row's.
  func globalAttribute(_ name: String) -> Attribute {
    let row = attributeRows.first { $0.name == name && $0.global }
    let kind = globalAttributes.first { $0.name == name }?.kind ?? row?.kind ?? .text
    return Attribute(name: name, kind: kind, required: false, enumName: upperCamel(name))
  }

  /// The attribute's name when one row of the table defines it or the row is the global one (`Dir`); with the
  /// element's in front when several rows define it and this row is one element's (`InputType`, `ButtonType`).
  /// A name Foundation has takes the first element's in front as well (`FormMethod`).
  private func enumName(for row: AttributeRow) -> String {
    let rows = attributeRows.filter { $0.name == row.name }.count
    if rows > 1 && !row.global && row.elements.count == 1
      || foundationEnumNames.contains(upperCamel(row.name))
    {
      return upperCamel(row.elements[0]) + upperCamel(row.name)
    }
    return upperCamel(row.name)
  }

  private static func attributeRow(_ row: [Cell], inputTypes: [String]) -> AttributeRow {
    let value = row[3].text
    return AttributeRow(
      name: row[0].text, elements: row[1].codes, global: row[1].text.contains("HTML elements"),
      value: value,
      kind: valueKind(value, inputTypes: inputTypes))
  }

  static func valueKind(_ value: String, inputTypes: [String]) -> ValueKind {
    let value = value.hasSuffix("*") ? String(value.dropLast()) : value
    if value == "Boolean attribute" { return .boolean }
    if value == "ID" { return .id }
    if value == "input type keyword" { return .keyword(inputTypes) }
    if value.contains("space-separated tokens") {
      if value.hasSuffix("consisting of IDs") { return .ids }
      if value.hasSuffix("consisting of valid non-empty URLs") { return .urls }
      let quoted = quotedKeywords(value)
      return quoted.isEmpty ? .text : .keywords(quoted)
    }
    if value.hasPrefix("\"") {
      // `"a"; "b"; the empty string`: the empty string is a synonym of one keyword and is left out. Any other
      // item (`a custom command keyword`) opens the list, which is then text.
      let items = value.split(separator: ";").map { $0.trimmingCharacters(in: .whitespaces) }.filter
      {
        !$0.isEmpty && $0 != "the empty string"
      }
      guard items.allSatisfy({ $0.hasPrefix("\"") && $0.hasSuffix("\"") && $0.count > 2 }) else {
        return .text
      }
      return .keyword(items.map { String($0.dropFirst().dropLast()) })
    }
    if value.hasPrefix("Valid integer") || value.hasPrefix("Valid non-negative integer") {
      return .integer
    }
    if value.hasPrefix("Valid URL") || value.hasPrefix("Valid non-empty URL") { return .url }
    return .text
  }

  private static func quotedKeywords(_ value: String) -> [String] {
    value.split(separator: "\"", omittingEmptySubsequences: false).enumerated().compactMap {
      index, piece in
      index % 2 == 1 && !piece.isEmpty ? String(piece) : nil
    }
  }
}

/// The global attributes this stage types, in the order an init takes and an element writes them. A kind of nil is
/// the attributes table's; the others differ from it: `id` is an `ID` (the table says text), `class` a list of
/// `Class`, `hidden` a `Bool` (the table's `until-found` is not typed yet).
let globalAttributes: [(name: String, kind: ValueKind?)] = [
  ("id", .id), ("class", .classes), ("hidden", .boolean), ("lang", nil), ("title", nil),
  ("tabindex", nil),
  ("dir", nil),
]

/// Enum names an attribute would take that Foundation declares (`Method`, the Objective-C runtime's, which Foundation
/// re-exports), found as `suffixedNames` were.
let foundationEnumNames: Set<String> = ["Method"]

/// The elements decision 4 makes two types each: one that takes and is phrasing, one `…Block` that takes and is flow.
let twoTypes: Set<String> = ["a", "ins", "del"]

/// Attributes an element must have, so its init gives them no default. The index does not say which; each is from
/// a section that does: `meter`'s `value` from form-elements.html ("The value attribute must be specified"), `img`'s
/// `alt` from decision 7.
let requiredAttributes: [(element: String, attribute: String)] = [
  ("img", "alt"), ("meter", "value"),
]

/// Elements whose index row maps to a category but which are not built this stage, each with its reason.
let handSkipped: [String: String] = [
  "style":
    "raw text: its text is written unescaped, which needs a writer of its own (`</style` refused)",
  "template":
    "the index lists its children as empty: its contents are a document fragment of their own",
]

/// The elements that have no end tag: the HTML syntax's void elements (https://html.spec.whatwg.org/multipage/syntax.html#void-elements,
/// not pinned; the index says only that their children are empty).
let voidElements: Set<String> = [
  "area", "base", "br", "col", "embed", "hr", "img", "input", "link", "meta", "source", "track",
  "wbr",
]

/// The `input` element's `type` keywords, in the order of input.html's keyword table: the index says only "input type
/// keyword".
func inputTypeKeywords(in page: String) throws -> [String] {
  guard let table = page.range(of: "id=attr-input-type-keywords"),
    let end = page.range(of: "</table>", range: table.upperBound..<page.endIndex)
  else {
    throw SpecError(description: "spec: input.html has no table with id attr-input-type-keywords")
  }
  var keywords: [String] = []
  var rest = page[table.upperBound..<end.lowerBound]
  while let anchor = rest.range(of: "attr-input-type-") {
    rest = rest[anchor.upperBound...]
    guard let suffix = rest.range(of: "-keyword") else { break }
    let keyword = String(rest[..<suffix.lowerBound])
    if !keywords.contains(keyword) { keywords.append(keyword) }
    rest = rest[suffix.upperBound...]
  }
  return keywords
}
