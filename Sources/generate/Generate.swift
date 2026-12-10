import Foundation

/// `swift run generate`: writes Sources/TypedHTML/Elements.generated.swift from the pinned index and ARIA in HTML,
/// Sources/TypedHTML/ARIA.generated.swift from WAI-ARIA (decision 14), and Sources/TypedHTML/Check.generated.swift, the
/// page check's tables, from all three (decision 33), and prints what it leaves out.
@main
enum Generate {
  static func main() throws {
    let root = packageRoot
    let spec = try readSpec(root: root)
    let problems = try additionProblems(spec: spec, root: root)
    guard problems.isEmpty else {
      throw SpecError(
        description: "Sources/generate/Additions.swift: " + problems.joined(separator: "; "))
    }
    let source = try Emitter(spec: spec).source
    try source.write(toFile: root + "/" + generatedPath, atomically: true, encoding: .utf8)
    print("wrote \(generatedPath): \(spec.elements.count) elements")
    let aria = try readARIA(root: root)
    try aria.source.write(toFile: root + "/" + ariaGeneratedPath, atomically: true, encoding: .utf8)
    print(
      "wrote \(ariaGeneratedPath): \(aria.properties.count) states and properties, \(aria.roles.count) roles"
    )
    try readCheckTables(root: root).source.write(
      toFile: root + "/" + checkGeneratedPath, atomically: true, encoding: .utf8)
    print("wrote \(checkGeneratedPath)")
    for skipped in spec.unmapped {
      print("not mapped: \(skipped.name): \(skipped.reason)")
    }
    for attribute in spec.rowless {
      print("no attributes-table row, typed String: \(attribute)")
    }
    for attribute in spec.openKeywordLists {
      print("open keyword list, typed String: \(attribute)")
    }
    for (name, reason) in omittedGlobalAttributes.sorted(by: { $0.key < $1.key }) {
      print("not taken: global \(name): \(reason)")
    }
    for omitted in omittedAttributes {
      print("not taken: \(omitted.element)'s \(omitted.attribute): \(omitted.reason)")
    }
    print("event handlers, not typed: \(spec.eventHandlers.joined(separator: ", "))")
    print(
      "not emitted (neither gomponents' nor an addition, decision 38), elements: \(spec.notEmittedElements.joined(separator: ", "))"
    )
    print("not emitted, attributes: \(spec.notEmittedAttributes.joined(separator: ", "))")
  }
}

let generatedPath = "Sources/TypedHTML/Elements.generated.swift"
let ariaGeneratedPath = "Sources/TypedHTML/ARIA.generated.swift"
let checkGeneratedPath = "Sources/TypedHTML/Check.generated.swift"

/// The package's root, found from this file's place in it, so the generator runs from any directory.
let packageRoot = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
  .deletingLastPathComponent()
  .deletingLastPathComponent().path

func readSpec(root: String) throws -> Spec {
  try Spec(
    indices: String(contentsOfFile: root + "/spec/indices.html", encoding: .utf8),
    input: String(contentsOfFile: root + "/spec/input.html", encoding: .utf8),
    groupingContent: String(contentsOfFile: root + "/spec/grouping-content.html", encoding: .utf8),
    htmlARIA: String(contentsOfFile: root + "/spec/html-aria.html", encoding: .utf8),
    emitted: readEmitted(root: root))
}

/// The problems of `addedElements` and `addedAttributes` against the pinned index and htmx's reference (decision 38).
func additionProblems(spec: Spec, root: String) throws -> [String] {
  additionProblems(
    elements: addedElements, attributes: addedAttributes, emitted: spec.emitted,
    indexElements: spec.indexElements, indexAttributes: Set(spec.attributeRows.map(\.name)),
    htmxReference: try String(contentsOfFile: root + "/spec/htmx/reference.html", encoding: .utf8))
}

func readARIA(root: String) throws -> ARIAEmitter {
  let page = try String(contentsOfFile: root + "/spec/wai-aria-1.2.html", encoding: .utf8)
  return ARIAEmitter(properties: try ariaProperties(in: page), roles: try ariaRoles(in: page))
}
