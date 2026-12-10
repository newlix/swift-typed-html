import Foundation
import Testing

@testable import generate

@Test func theGeneratedFileIsWhatTheGeneratorWritesNow() throws {
  let spec = try readSpec(root: packageRoot)
  let want = try Emitter(spec: spec).source
  let got = try String(contentsOfFile: packageRoot + "/" + generatedPath, encoding: .utf8)
  #expect(
    got == want, "Sources/TypedHTML/Elements.generated.swift is stale: run swift run generate")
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
