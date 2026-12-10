import Foundation

/// What an attribute's value is, read from the attributes table's Value column (decision 6).
enum ValueKind: Equatable {
  case text
  case boolean
  /// A keyword list of exactly `"true"` and `"false"` (`draggable`, `spellcheck`): a `Bool?`, written as the keyword,
  /// as absent and false differ (decision 24).
  case trueFalse
  case integer
  case url
  case urls
  case id
  case ids
  case classes
  /// "Valid BCP 47 language tag" (`lang`, `hreflang`, `srclang`): a `LanguageTag`, checked where the element takes it.
  case languageTag
  /// Text a name requires (decision 42): `Words`, checked where the element takes it.
  case words
  /// A form control's `name` (decision 43): `FormName`, checked where the element takes it.
  case formName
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
  /// The fields of one of decision 3's elements, which replace `children`.
  let structure: Structure?
  /// The structured elements the index's Parents column names: where an element of no category may stand.
  let parents: [String]
  /// What ARIA in HTML allows it: `aria:` (and `hx:`, decision 27) and `role:` (decision 25).
  let allowance: ARIAAllowance
  /// The attributes the index lists on it that TypedHTML types or leaves out by a decision, which `attributes:`
  /// refuses; one not emitted (decision 38) it accepts.
  let refusedAttributes: [String]
}

/// An element the generator leaves out, and why.
struct Skipped {
  let name: String
  let reason: String
}

/// The tables the index gives, read into elements this stage builds and the ones it leaves out.
struct Spec {
  var elements: [Element] = []
  var unmapped: [Skipped] = []
  /// Attributes whose value the generator types as `String` because its keyword list is open.
  var openKeywordLists: [String] = []
  var attributeRows: [AttributeRow] = []
  /// Attributes the elements table lists with no row of the attributes table for that element: typed `String`.
  var rowless: [String] = []
  /// Event handler attributes (`body`'s `onload`) the elements table lists: not typed, as no element's are.
  var eventHandlers: [String] = []
  /// The elements of the index neither gomponents nor an addition names (decision 38): a site writes one through `Raw`.
  var notEmittedElements: [String] = []
  /// An element's attributes neither gomponents nor an addition names, as `element's attribute` (decision 38): a
  /// site writes one through `attributes:`.
  var notEmittedAttributes: [String] = []
  /// Every element name the index's elements table lists, built or not.
  var indexElements: Set<String> = []
  /// The Swift case names of a keyword list whose keywords are no names of their own (`ol`'s `type`: `1`, `a`, `A`).
  var caseNames: [[String]: [String]] = [:]

  /// ARIA in HTML's rows, read for each element's `allowance`.
  let ariaRows: [(id: String, allowance: ARIAAllowance)]
  let emitted: Emitted

  init(
    indices page: String, input inputPage: String, groupingContent groupingPage: String,
    htmlARIA htmlARIAPage: String, emitted: Emitted
  ) throws {
    self.emitted = emitted
    ariaRows = try ariaAllowances(in: htmlARIAPage)
    let inputTypes = try inputTypeKeywords(in: inputPage)
    let olTypes = try olTypeStates(in: groupingPage)
    caseNames[olTypes.map(\.keyword)] = olTypes.map { lowerCamel($0.state) }
    attributeRows = try tableRows(captioned: "List of attributes", in: page).map {
      Self.attributeRow($0, inputTypes: inputTypes)
    }
    let elementRows = try tableRows(captioned: "List of elements", in: page)
    indexElements = Set(elementRows.flatMap { $0[0].codes })
    let phrasingNames = Set(
      elementRows.filter { $0[2].items.contains("phrasing") }.flatMap { $0[0].codes })
    for row in elementRows {
      let names = row[0].codes
      guard !names.isEmpty else {
        unmapped.append(Skipped(name: row[0].text, reason: "the row names no element"))
        continue
      }
      for name in names {
        try classify(name: name, row: row, phrasingNames: phrasingNames)
      }
    }
    let built = Set(elements.map(\.name))
    for row in attributeRows
    where row.value.hasPrefix("\"") && row.kind == .text && emitted.attributes.contains(row.name) {
      let users = row.elements.filter(built.contains)
      if !users.isEmpty {
        openKeywordLists.append("\(row.name) (\(users.joined(separator: ", ")))")
      }
    }
  }

  private mutating func classify(name: String, row: [Cell], phrasingNames: Set<String>) throws {
    if let reason = handSkipped[name] {
      unmapped.append(Skipped(name: name, reason: reason))
      return
    }
    guard emitted.elements.contains(name) else {
      notEmittedElements.append(name)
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
    // An element of no category stands only in a structured element's field. A starred parent of several types
    // (`div*`: a div in a dl, or a select's) holds it only as one of them, which names its own parent (`DlDiv`), so
    // it is left out.
    let parents = row[3].items.compactMap { item -> String? in
      let parent = item.hasSuffix("*") ? String(item.dropLast()) : item
      guard let variants = structures[parent] else { return nil }
      return item.hasSuffix("*") && variants.count > 1 ? nil : parent
    }
    if let variants = structures[name] {
      for structure in variants {
        let names = emittedOnly(structure.attributes ?? taken(row[5].codes, of: name), of: name)
        elements.append(
          Element(
            name: name, description: row[1].text, categories: categories, children: .nothing,
            attributes: attributes(names, of: name, required: structure.required),
            globalOverrides: globalOverrides(of: name), structure: structure,
            parents: structure.parents ?? parents,
            allowance: try ariaAllowance(for: name, rows: ariaRows),
            refusedAttributes: refused(row[5].codes, of: name)))
      }
      return
    }
    // An element of no category (`li`, `td`) conforms to `Node` alone and stands only in its parent's field.
    guard elementKinds.isEmpty else {
      unmapped.append(
        Skipped(
          name: name, reason: "children \"\(row[4].text)\" name element kinds: give it a Structure")
      )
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
    elements.append(
      Element(
        name: name, description: row[1].text, categories: categories, children: children,
        attributes: attributes(
          emittedOnly(taken(row[5].codes, of: name), of: name), of: name, required: []),
        globalOverrides: globalOverrides(of: name), structure: nil, parents: parents,
        allowance: try ariaAllowance(for: name, rows: ariaRows),
        refusedAttributes: refused(row[5].codes, of: name)))
  }

  /// The row's attributes but the omitted ones and the event handlers, which are recorded.
  private mutating func taken(_ names: [String], of name: String) -> [String] {
    names.filter { attribute in
      if attribute.hasPrefix("on") {
        eventHandlers.append("\(name)'s \(attribute)")
        return false
      }
      return !omittedAttributes.contains { $0.element == name && $0.attribute == attribute }
    }
  }

  /// The names gomponents or an addition has; the others are recorded (decision 38).
  private mutating func emittedOnly(_ names: [String], of name: String) -> [String] {
    names.filter { attribute in
      if emitted.attributes.contains(attribute) { return true }
      let dropped = "\(name)'s \(attribute)"
      if !notEmittedAttributes.contains(dropped) { notEmittedAttributes.append(dropped) }
      return false
    }
  }

  /// The row's attributes `attributes:` refuses on the element: each one emitted, as a parameter writes it (but where
  /// one of the element's several types leaves it out by decision 20 or 29: `InlineScript`'s `src`), and each left out
  /// by a decision, as a parameter writes what it stands for (decision 28).
  private func refused(_ names: [String], of name: String) -> [String] {
    names.filter { attribute in
      !attribute.hasPrefix("on")
        && (emitted.attributes.contains(attribute)
          || omittedAttributes.contains { $0.element == name && $0.attribute == attribute })
    }
  }

  private mutating func attributes(
    _ names: [String], of name: String, required structureRequired: Set<String>
  ) -> [Attribute] {
    var attributes: [Attribute] = []
    for attribute in names {
      let required =
        structureRequired.contains(attribute)
        || requiredAttributes.contains { $0.element == name && $0.attribute == attribute }
      guard
        let found = attributeRows.first(where: {
          $0.name == attribute && $0.elements.contains(name)
        })
      else {
        rowless.append("\(name)'s \(attribute)")
        attributes.append(Attribute(name: attribute, kind: .text, required: required, enumName: ""))
        continue
      }
      let kind =
        wordsAttributes.contains { $0.element == name && $0.attribute == attribute }
        ? .words : found.kind
      attributes.append(
        Attribute(name: attribute, kind: kind, required: required, enumName: enumName(for: found)))
    }
    return attributes
  }

  private func globalOverrides(of name: String) -> [String: Attribute] {
    var overrides: [String: Attribute] = [:]
    for global in globalAttributes {
      let shared = globalAttribute(global.name).kind
      // `link`'s, `abbr`'s and `dfn`'s title rows say what their title means, not another value set.
      if let own = attributeRows.first(where: {
        $0.name == global.name && $0.elements.contains(name)
      }),
        own.kind != shared && !(shared == .words && own.kind == .text)
      {
        overrides[global.name] = Attribute(
          name: global.name, kind: own.kind, required: false, enumName: enumName(for: own))
      }
    }
    return overrides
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
    // form-control-infrastructure.html, the name attribute: "its value must not be the empty string or isindex".
    let isFormControlName =
      row[0].text == "name"
      && row[2].text.hasPrefix("Name of the element to use for form submission")
    return AttributeRow(
      name: row[0].text, elements: row[1].codes, global: row[1].text.contains("HTML elements"),
      value: value,
      kind: isFormControlName ? .formName : valueKind(value, inputTypes: inputTypes))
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
      let keywords = items.map { String($0.dropFirst().dropLast()) }
      return keywords == ["true", "false"] ? .trueFalse : .keyword(keywords)
    }
    if value.hasPrefix("Valid integer") || value.hasPrefix("Valid non-negative integer") {
      return .integer
    }
    if value.hasPrefix("Valid BCP 47 language tag") { return .languageTag }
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

/// The global attributes TypedHTML types, in the order an init takes and an element writes them. A kind of nil is
/// the attributes table's; the others differ from it: `id` is an `ID` (the table says text), `class` a list of
/// `Class`, `hidden` a `Bool` (the table's `until-found` is not typed yet), `title` `Words` (decision 42: dom.html's
/// empty title, "no advisory information", is not written, as `lang=""` is not).
let globalAttributes: [(name: String, kind: ValueKind?)] = [
  ("id", .id), ("class", .classes), ("hidden", .boolean), ("lang", nil), ("title", .words),
  ("tabindex", nil), ("dir", nil), ("autocapitalize", nil), ("autofocus", nil),
  ("contenteditable", nil), ("draggable", nil), ("enterkeyhint", nil), ("inert", nil),
  ("inputmode", nil), ("nonce", nil), ("popover", nil), ("spellcheck", nil), ("translate", nil),
]

/// The global attributes of the attributes table TypedHTML does not type, each with its reason (decision 24): a site
/// writes one through `attributes:`.
let omittedGlobalAttributes: [String: String] = [
  "accesskey":
    "its shortcuts collide with those of the browser and of screen readers, and no site of the evidence uses one",
  "autocorrect":
    "its list (on, off) is form autocomplete's, whose enum decision 16 would rename after it; no site uses it",
  "customelementregistry": "custom elements are not built",
  "headingoffset": "new to the specification; no site uses it",
  "headingreset": "new to the specification; no site uses it",
  "is": "customized built-in elements are not built",
  "itemid": "microdata: a site gives structured data as JSON-LD in an InlineScript",
  "itemprop": "microdata: a site gives structured data as JSON-LD in an InlineScript",
  "itemref": "microdata: a site gives structured data as JSON-LD in an InlineScript",
  "itemscope": "microdata: a site gives structured data as JSON-LD in an InlineScript",
  "itemtype": "microdata: a site gives structured data as JSON-LD in an InlineScript",
  "slot": "shadow trees are not built",
  "style": "styles belong in the stylesheet, where a class names them",
  "writingsuggestions": "new to the specification; no site uses it",
]

/// Enum names an attribute would take that Foundation declares (`Method`, the Objective-C runtime's, which Foundation
/// re-exports), found as `suffixedNames` were.
let foundationEnumNames: Set<String> = ["Method"]

/// The elements decision 4 makes two types each: one that takes and is phrasing, one `…Block` that takes and is flow.
let twoTypes: Set<String> = ["a", "ins", "del"]

/// Attributes an element must have, so its init gives them no default. The index does not say which; each is from
/// a section that does: `meter`'s `value` from form-elements.html ("The value attribute must be specified"), `track`'s
/// `src` from media.html ("This attribute must be present"), `img`'s `alt` from decision 7. Those of decision 3's
/// elements are their `Structure`'s.
let requiredAttributes: [(element: String, attribute: String)] = [
  ("img", "alt"), ("meter", "value"), ("track", "src"),
]

/// The attributes whose text names or stands for something, so is never empty: `Words` (decision 42). input.html, the
/// image button's alt: "must contain a non-empty string giving the label"; media.html, the track's label: "if the
/// attribute is present, must not be the empty string"; form-elements.html, the optgroup's label: "gives the name of
/// the group". The global `title` is `globalAttributes`'.
let wordsAttributes: [(element: String, attribute: String)] = [
  ("input", "alt"), ("optgroup", "label"), ("track", "label"),
]

/// Elements of the index not built, each with its reason.
let handSkipped: [String: String] = [
  "title": "Head writes it from its required title (decision 19)",
  "selectedcontent":
    "a button in a select, where the button and its selectedcontent are not built (decision 22)",
  "svg": "written by hand with the subset of SVG sites draw (decision 30)",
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

/// The `ol` element's `type` keywords with their states, in the order of grouping-content.html's table: `1` is
/// `decimal`, `a` `lower-alpha`. The index gives the keywords alone, and `a` and `A` are one Swift name lowercased.
func olTypeStates(in page: String) throws -> [(keyword: String, state: String)] {
  var states: [(keyword: String, state: String)] = []
  var rest = page[...]
  while let anchor = rest.range(of: "id=attr-ol-type-keyword-") {
    rest = rest[anchor.upperBound...]
    guard let space = rest.firstIndex(of: " "), let code = rest.range(of: "<code>"),
      let end = rest.range(of: "</code>")
    else { break }
    states.append(
      (keyword: String(rest[code.upperBound..<end.lowerBound]), state: String(rest[..<space])))
    rest = rest[end.upperBound...]
  }
  guard !states.isEmpty else {
    throw SpecError(description: "spec: grouping-content.html has no ids attr-ol-type-keyword-")
  }
  return states
}
