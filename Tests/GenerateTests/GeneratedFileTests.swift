import Foundation
import Testing

@testable import generate

@Test func theGeneratedFileIsWhatTheGeneratorWritesNow() throws {
  let spec = try readSpec(root: packageRoot)
  let want = try Emitter(spec: spec).source
  let got = try String(contentsOfFile: packageRoot + "/" + generatedPath, encoding: .utf8)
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
  ("\"true\"; \"false\"; the empty string", .trueFalse),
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
    "Dir", "BdoDir", "InputType", "ButtonType", "FormAutocomplete", "FormMethod", "Enctype",
  ] {
    #expect(names.contains(want), "no enum \(want) among \(names.sorted())")
  }
  #expect(!names.contains("Method"), "Method is Foundation's (the Objective-C runtime's)")
  #expect(!names.contains("Formmethod"), "formmethod shares method's list, so its enum")
}

@Test func olTypeKeywordsAreNamedForTheirStates() throws {
  let spec = try readSpec(root: packageRoot)
  #expect(
    spec.caseNames[["1", "a", "A", "i", "I"]]
      == ["decimal", "lowerAlpha", "upperAlpha", "lowerRoman", "upperRoman"])
}

// An element the index adds or reshapes is built or named here with its reason, never dropped unseen.
@Test func everyElementOfTheIndexIsBuiltOrLeftOutWithAReason() throws {
  let spec = try readSpec(root: packageRoot)
  #expect(
    Set(spec.unmapped.map(\.name))
      == ["math", "selectedcontent", "svg", "title", "autonomous custom elements"])
}

// A global attribute the index adds is typed or named here with its reason (decision 24).
@Test func everyGlobalAttributeIsTypedOrLeftOutWithAReason() throws {
  let spec = try readSpec(root: packageRoot)
  let rows = Set(spec.attributeRows.filter(\.global).map(\.name))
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
  ("meta", ARIAAllowance(aria: false, role: false)),
  ("html", ARIAAllowance(aria: false, role: false)),
  ("button", ARIAAllowance(aria: true, role: true)),
  ("body", ARIAAllowance(aria: true, role: false)),
  ("input", ARIAAllowance(aria: true, role: true)),
  ("h3", ARIAAllowance(aria: true, role: true)),
  ("picture", ARIAAllowance(aria: true, role: false)),
  ("form", ARIAAllowance(aria: true, role: true)),
])
func ariaInHTMLGivesEachElementItsAllowance(element: String, want: ARIAAllowance) throws {
  let spec = try readSpec(root: packageRoot)
  #expect(try ariaAllowance(for: element, rows: spec.ariaRows) == want)
}
