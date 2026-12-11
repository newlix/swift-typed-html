import Foundation
import Testing

@testable import generate

@Test func theGeneratedFileIsWhatTheGeneratorWritesNow() throws {
  let spec = try readSpec(root: packageRoot)
  let want = try Emitter(spec: spec).source
  let got = try String(contentsOfFile: packageRoot + "/" + elementsGeneratedPath, encoding: .utf8)
  #expect(
    got == want, "Sources/TypedHTML/Elements.generated.swift is stale: run swift run generate")
  let ariaWant = try readARIA(root: packageRoot).source
  let ariaGot = try String(contentsOfFile: packageRoot + "/" + ariaGeneratedPath, encoding: .utf8)
  #expect(
    ariaGot == ariaWant, "Sources/TypedHTML/ARIA.generated.swift is stale: run swift run generate")
  let checkWant = try readCheckTables(root: packageRoot).source
  let checkGot = try String(contentsOfFile: packageRoot + "/" + checkGeneratedPath, encoding: .utf8)
  #expect(
    checkGot == checkWant,
    "Sources/TypedHTML/Check.generated.swift is stale: run swift run generate")
  let svg = try String(
    contentsOfFile: packageRoot + "/Sources/TypedHTML/SVG.swift", encoding: .utf8)
  let svgGot = try String(contentsOfFile: packageRoot + "/" + svgRefusalsPath, encoding: .utf8)
  #expect(
    try svgGot == svgRefusalsSource(svg: svg),
    "Sources/TypedHTML/SVGRefusals.generated.swift is stale: run swift run generate")
  let namesWant = try elementNamesSource(root: packageRoot, elements: want)
  let namesGot = try String(contentsOfFile: packageRoot + "/" + elementNamesPath, encoding: .utf8)
  #expect(
    namesGot == namesWant,
    "Sources/SourceRules/ElementNames.generated.swift is stale: run swift run generate")
  let hx = try String(contentsOfFile: packageRoot + "/Sources/TypedHTML/Hx.swift", encoding: .utf8)
  let attributesGot = try String(
    contentsOfFile: packageRoot + "/" + attributeNamesPath, encoding: .utf8)
  #expect(
    try attributesGot == attributeNamesSource(elements: want, svg: svg, hx: hx),
    "Sources/SourceRules/AttributeNames.generated.swift is stale: run swift run generate")
}

@Test func theAttributeNamesAreEachElementsTypedNames() throws {
  let source = try attributeNamesSource(
    elements: Emitter(spec: readSpec(root: packageRoot)).source,
    svg: String(contentsOfFile: packageRoot + "/Sources/TypedHTML/SVG.swift", encoding: .utf8),
    hx: String(contentsOfFile: packageRoot + "/Sources/TypedHTML/Hx.swift", encoding: .utf8))
  for row in [
    "  \"A\": TypedAttributes(own: [\"href\": \"pass it as href:\", \"target\": \"pass it as target:\", \"download\": \"pass it as download:\", \"rel\": \"pass it as rel:\", \"type\": \"pass it as type:\", \"referrerpolicy\": \"pass it as referrerpolicy:\"], globals: htmlTypedGlobals, aria: true),\n",
    "  \"SVG\": TypedAttributes(own: [\"viewBox\": \"pass it as viewBox:\", \"preserveAspectRatio\": \"pass it as preserveAspectRatio:\", \"width\": \"pass it as width:\", \"height\": \"pass it as height:\"], globals: svgTypedGlobals, aria: true),\n",
    "  \"G\": TypedAttributes(own: [:], globals: svgTypedGlobals, aria: false),\n",
    "\"fill\": \"a line has no inside to fill: leave it out\"",
    "  \"hx-get\",\n", "  \"tabindex\": \"pass it as tabindex:\",\n",
    "  \"stroke-width\": \"pass it as strokeWidth:\",\n",
  ] {
    #expect(source.contains(row), "no \(row)")
  }
}

/// SVGCommon's own: each typed parameter, then each left-out name typed does not hold, as its init lets typed win;
/// a value is a literal or a string constant of the file, and a `]` inside a string does not end the table.
@Test func anSVGElementsLeftOutTableIsReadAsTheLibraryWritesIt() throws {
  let elements = try Emitter(spec: readSpec(root: packageRoot)).source
  let hx = try String(contentsOfFile: packageRoot + "/Sources/TypedHTML/Hx.swift", encoding: .utf8)
  func svg(_ leftOut: String) -> String {
    #"""
    private let svgTypedAttributes: [String: String] = [
      "fill": "pass it as fill:",
    ]

    private let boxText = "a box: give it [inside]"
    private let boxLeftOut: [String: String] = [
    \#(leftOut)
    ]

    public struct Box: SVGContent, WalkedNode {
      init() {
        let common = SVGCommon(
          element: "Box", typed: ["fill", "width"], leftOut: boxLeftOut, id: id, aria: true)
      }
    }
    """#
  }
  let source = try attributeNamesSource(
    elements: elements,
    svg: svg(#""fill": "dup", "stroke": boxText, "stroke-width": "Box \"x\" has [none]","#), hx: hx)
  #expect(
    source.contains(
      #"  "Box": TypedAttributes(own: ["fill": "pass it as fill:", "width": "pass it as width:", "stroke": "a box: give it [inside]", "stroke-width": "Box \"x\" has [none]"], globals: svgTypedGlobals, aria: true),"#
        + "\n"))
  #expect(throws: SpecError.self) {
    try attributeNamesSource(elements: elements, svg: svg(#""stroke": missingText,"#), hx: hx)
  }
}

/// Each public protocol refining `Node`, through any other, but a part's.
@Test func theNodeProtocolsAreThoseRefiningNodeButAPartsOwn() throws {
  let sources = [
    "public protocol Node: Sendable {\n  func render()\n}\npublic protocol Flow: Node {}\n",
    "public protocol Tile: Flow, Sendable {}\npublic protocol FlowPart: Flow {\n}\npublic protocol Other {}\n",
    "protocol Hidden: Node {}\npublic protocol Cell: Tile where Self: Sendable {}\n",
  ]
  #expect(nodeProtocolNames(in: sources) == ["Cell", "Flow", "Node", "Tile"])
  let source = try elementNamesSource(
    root: packageRoot, elements: Emitter(spec: readSpec(root: packageRoot)).source)
  #expect(
    source.contains(
      #"package let nodeProtocolNames: Set<String> = ["Flow", "Heading", "Metadata", "Node", "Phrasing", "PhrasingOrHeading", "SVGContent", "SelectOption", "TableCell"]"#
        + "\n"))
}

@Test func theElementNamesAreEveryElementType() throws {
  let source = try elementNamesSource(
    root: packageRoot, elements: Emitter(spec: readSpec(root: packageRoot)).source)
  for name in ["Div", "H1", "Document", "DlDiv", "ABlock", "SVG", "Line", "SVGTitle", "Raw"] {
    #expect(source.contains("  \"\(name)\",\n"), "no \(name)")
  }
  for name in ["Text", "ARIA", "Hx", "DlGroup", "Attribute"] {
    #expect(!source.contains("  \"\(name)\",\n"), "\(name) is no element")
  }
}

@Test(arguments: [
  ("Boolean attribute", ValueKind.boolean),
  ("ID*", .id),
  ("Unordered set of unique space-separated tokens consisting of IDs*", .ids),
  ("Valid non-empty URL potentially surrounded by spaces", .url),
  ("Set of space-separated tokens consisting of valid non-empty URLs", .urls),
  ("Valid non-negative integer greater than zero", .integer),
  (
    "\"anonymous\"; \"use-credentials\"; the empty string",
    .keyword(["anonymous", "use-credentials"])
  ),
  ("\"close\"; \"show-modal\"; a custom command keyword", .text),
  ("Valid floating-point number*", .text),
  ("\"true\"; \"false\"; the empty string", .keywordPair(on: "true", off: "false")),
  ("\"on\"; \"off\"", .keywordPair(on: "on", off: "off")),
  ("\"yes\"; \"no\"; the empty string", .keywordPair(on: "yes", off: "no")),
  (
    "Unordered set of unique space-separated tokens, ASCII case-insensitive, consisting of \"allow-forms\"\"allow-popups\"",
    .keywords(["allow-forms", "allow-popups"])
  ),
])
func anAttributesValueColumnGivesItsKind(value: String, want: ValueKind) {
  #expect(Spec.valueKind(value, inputTypes: []) == want)
}

@Test func keywordEnumsAreNamedAsDecision16Says() throws {
  let names = Set(try Emitter(spec: readSpec(root: packageRoot)).enumNames.values)
  for want in [
    "Dir", "InputType", "ButtonType", "FormMethod", "Enctype",
  ] {
    #expect(names.contains(want), "no enum \(want) among \(names.sorted())")
  }
  #expect(!names.contains("Method"), "Method is Foundation's (the Objective-C runtime's)")
  #expect(!names.contains("Formmethod"), "formmethod shares method's list, so its enum")
  for pair in ["FormAutocomplete", "Autocorrect", "Translate"] {
    #expect(!names.contains(pair), "\(pair)'s list is a keyword pair, so a Bool")
  }
}

@Test func eachSuffixedNameIsAFoundationType() {
  let foundationTypes: [String: Any.Type] = ["data": Data.self, "progress": Progress.self]
  #expect(Set(foundationTypes.keys) == suffixedNames)
  #if canImport(ObjectiveC)
    let enumTypes: [String: Any.Type] = ["Method": Method.self]
    #expect(Set(enumTypes.keys) == foundationEnumNames)
  #endif
}

@Test(arguments: [
  (
    "Roles: menuitemcheckbox, option or switch; button if used with aria-pressed. (checkbox is also allowed, but NOT RECOMMENDED.) Authors MUST NOT use the aria-checked attribute",
    "el-input-checkbox",
    #".only(["button", "checkbox", "menuitemcheckbox", "option", "switch"])"#
  ),
  (
    "Roles: group, none or presentation. (If not a descendant of an article, then role=banner is also allowed, but NOT RECOMMENDED. Otherwise, role=generic is also allowed, but SHOULD NOT be used.) Naming Prohibited if exposed as generic.",
    "el-header", #".only(["banner", "generic", "group", "none", "presentation"])"#
  ),
  (
    "Roles: button or link. (img or image is also allowed, but NOT RECOMMENDED.) DPub Role: doc-cover",
    "el-img", #".only(["button", "image", "img", "link"])"#
  ),
  ("No role other than link, which is NOT RECOMMENDED.", "el-area", #".only(["link"])"#),
  ("No role Naming Prohibited Otherwise, global aria-* attributes.", "el-legend", ".noRole"),
])
func anARIAInHTMLCellGivesItsAllowedRoles(cell: String, row: String, want: String) {
  #expect(allowedRoles(cell, row: row) == want)
}

@Test(arguments: [
  (
    "No role Naming Prohibited Otherwise, global aria-* attributes.",
    #".forRole(namingProhibited: true, applicableRole: nil, extra: [])"#
  ),
  (
    "Naming Prohibited if exposed as generic. Otherwise, global aria-* attributes",
    #".forRole(namingProhibited: false, applicableRole: nil, extra: [])"#
  ),
  (
    "Global aria-* attributes, aria-disabled, aria-invalid and aria-required attributes.",
    #".forRole(namingProhibited: false, applicableRole: nil, extra: ["aria-disabled", "aria-invalid", "aria-required"])"#
  ),
  (
    "Role: alertdialog. Global aria-* attributes and any aria-* attributes applicable to the dialog role.",
    #".forRole(namingProhibited: false, applicableRole: "dialog", extra: [])"#
  ),
  ("No role or aria-* attributes", ".noAttributes"),
  (
    "Roles: none or presentation Authors MAY specify the aria-hidden attribute on the br element. Otherwise, no other allowed aria-* attributes.",
    ".onlyHidden"
  ),
])
func anARIAInHTMLCellGivesItsAllowedARIA(cell: String, want: String) {
  #expect(allowedARIA(cell) == want)
}

@Test func olTypeKeywordsAreNamedForTheirStates() throws {
  let spec = try readSpec(root: packageRoot)
  #expect(
    spec.caseNames[["1", "a", "A", "i", "I"]]
      == ["decimal", "lowerAlpha", "upperAlpha", "lowerRoman", "upperRoman"])
}

// Decision 38.
@Test func everyElementOfTheIndexIsBuiltOrLeftOutWithAReason() throws {
  let spec = try readSpec(root: packageRoot)
  #expect(
    Set(spec.unmapped.map(\.name)) == [
      "selectedcontent", "svg", "title", "autonomous custom elements",
    ])
  #expect(spec.notEmittedElements == ["bdi", "bdo", "map", "math"])
}

// Decision 38.
@Test func everyEmittedNameIsGomponentsOrAnAddition() throws {
  let spec = try readSpec(root: packageRoot)
  let elements = spec.emitted.gomponentsElements.union(addedElements.map(\.name))
  let attributes = spec.emitted.gomponentsAttributes.union(addedAttributes.map(\.name))
  for element in spec.elements {
    #expect(elements.contains(element.name), "element \(element.name) is emitted")
    for attribute in element.attributes + element.globalOverrides.values {
      #expect(
        attributes.contains(attribute.name), "\(element.name)'s \(attribute.name) is emitted")
    }
  }
  for global in globalAttributes {
    #expect(attributes.contains(global.name), "global \(global.name) is emitted")
  }
}

@Test func theAdditionsAreRowsOfThePinnedPagesWithTheirNeeds() throws {
  let spec = try readSpec(root: packageRoot)
  #expect(try additionProblems(spec: spec, root: packageRoot) == [])
}

@Test(arguments: [
  (
    Addition(name: "command", need: " "),
    "command: no need written: name the site or part that needs it, and why"
  ),
  (Addition(name: "class", need: "x"), "attribute class: gomponents has it: remove the addition"),
  (
    Addition(name: "tooltip", need: "x"),
    "attribute tooltip: no row of spec/indices.html's attributes table or of htmx's reference: correct the name"
  ),
  (
    Addition(name: "hx-swap-oob", need: "x"),
    "attribute hx-swap-oob: no row of spec/indices.html's attributes table or of htmx's reference: correct the name"
  ),
])
func anAdditionWithoutANeedOrARowIsRefused(addition: Addition, want: String) throws {
  let spec = try readSpec(root: packageRoot)
  let got = additionProblems(
    elements: [], attributes: [addition], emitted: spec.emitted, indexElements: spec.indexElements,
    indexAttributes: Set(spec.attributeRows.map(\.name)), htmxReference: "")
  #expect(got == [want])
}

@Test func anElementAdditionIsARowOfTheIndexGomponentsLacks() throws {
  let spec = try readSpec(root: packageRoot)
  let got = additionProblems(
    elements: [
      Addition(name: "bdi", need: "x"), Addition(name: "div", need: "x"),
      Addition(name: "marquee", need: "x"),
    ], attributes: [], emitted: spec.emitted, indexElements: spec.indexElements,
    indexAttributes: [],
    htmxReference: "")
  #expect(
    got == [
      "element div: gomponents has it: remove the addition",
      "element marquee: no row of spec/indices.html's elements table: correct the name",
    ])
}

@Test func anHtmxAdditionIsARowOfHtmxsReference() throws {
  let spec = try readSpec(root: packageRoot)
  let reference = try String(
    contentsOfFile: packageRoot + "/spec/htmx/reference.html", encoding: .utf8)
  let got = additionProblems(
    elements: [], attributes: [Addition(name: "hx-swap-oob", need: "x")], emitted: spec.emitted,
    indexElements: spec.indexElements, indexAttributes: [], htmxReference: reference)
  #expect(got == [])
}

@Test func gomponentsNamesAreReadFromItsGoSource() throws {
  let emitted = try readEmitted(root: packageRoot)
  #expect(emitted.gomponentsElements.count == 111)
  #expect(emitted.gomponentsAttributes.count == 91)
  #expect(emitted.gomponentsElements.isSuperset(of: ["div", "html", "data", "slot", "style"]))
  #expect(!emitted.gomponentsAttributes.contains("aria-"))
  #expect(!emitted.gomponentsAttributes.contains("data-"))
  #expect(throws: SpecError.self) {
    try Emitted(elementsSource: "func Div() {}", attributesSource: "g.Attr(\"class\")")
  }
}

// Decision 24.
@Test func everyGlobalAttributeIsTypedOrLeftOutWithAReason() throws {
  let spec = try readSpec(root: packageRoot)
  let rows = Set(spec.attributeRows.filter(\.isGlobal).map(\.name))
  let decided = Set(globalAttributes.map(\.name)).union(omittedGlobalAttributes.keys)
  #expect(rows == decided)
}

@Test func aKeywordNoneIsNamedForItsEnum() {
  #expect(caseName("none", in: "Preload") == "noPreload")
  #expect(caseName("plaintext-only", in: "Contenteditable") == "plaintextOnly")
}

@Test func theRolesAreThoseAnAuthorMayWrite() throws {
  let roles = try readARIA(root: packageRoot).roles
  #expect(roles.contains("tablist"))
  #expect(!roles.contains("widget"), "abstract")
  #expect(!roles.contains("directory"), "deprecated in ARIA 1.2")
  #expect(!roles.contains("none"), "presentation's synonym, which no case can be named")
}

@Test func ariaValueTypesMapToTheirKinds() throws {
  let properties = try readARIA(root: packageRoot).properties
  let kinds = Dictionary(uniqueKeysWithValues: properties.map { ($0.name, $0.kind) })
  #expect(kinds["aria-busy"] == .trueFalse)
  #expect(kinds["aria-expanded"] == .trueFalseUndefined)
  #expect(kinds["aria-pressed"] == .tristate)
  #expect(kinds["aria-describedby"] == .idReferenceList)
  #expect(kinds["aria-current"] == .token(["page", "step", "location", "date", "time", "true"]))
  #expect(kinds["aria-grabbed"] == nil, "deprecated in ARIA 1.1")
}

@Test(arguments: [
  ("meta", ARIAAllowance(allowsARIA: false, allowsRole: false)),
  ("html", ARIAAllowance(allowsARIA: false, allowsRole: false)),
  ("button", ARIAAllowance(allowsARIA: true, allowsRole: true)),
  ("body", ARIAAllowance(allowsARIA: true, allowsRole: false)),
  ("input", ARIAAllowance(allowsARIA: true, allowsRole: true)),
  ("h3", ARIAAllowance(allowsARIA: true, allowsRole: true)),
  ("picture", ARIAAllowance(allowsARIA: true, allowsRole: false)),
  ("form", ARIAAllowance(allowsARIA: true, allowsRole: true)),
])
func ariaInHTMLGivesEachElementItsAllowance(element: String, want: ARIAAllowance) throws {
  let spec = try readSpec(root: packageRoot)
  #expect(try ariaAllowance(for: element, rows: spec.ariaRows) == want)
}
