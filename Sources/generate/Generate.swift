import Foundation

/// `swift run generate`: writes Sources/TypedHTML/Elements.generated.swift from the pinned index (decision 14) and
/// prints the elements it leaves out.
@main
enum Generate {
  static func main() throws {
    let root = packageRoot
    let spec = try readSpec(root: root)
    let source = try Emitter(spec: spec).source
    try source.write(toFile: root + "/" + generatedPath, atomically: true, encoding: .utf8)
    print("wrote \(generatedPath): \(spec.elements.count) elements")
    for skipped in spec.unmapped {
      print("not mapped: \(skipped.name): \(skipped.reason)")
    }
    for attribute in spec.rowless {
      print("no attributes-table row, typed String: \(attribute)")
    }
    for attribute in spec.openKeywordLists {
      print("open keyword list, typed String: \(attribute)")
    }
    for omitted in omittedAttributes {
      print("not taken: \(omitted.element)'s \(omitted.attribute): \(omitted.reason)")
    }
    print("event handlers, not typed: \(spec.eventHandlers.joined(separator: ", "))")
  }
}

let generatedPath = "Sources/TypedHTML/Elements.generated.swift"

/// The package's root, found from this file's place in it, so the generator runs from any directory.
let packageRoot = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
  .deletingLastPathComponent()
  .deletingLastPathComponent().path

func readSpec(root: String) throws -> Spec {
  try Spec(
    indices: String(contentsOfFile: root + "/spec/indices.html", encoding: .utf8),
    input: String(contentsOfFile: root + "/spec/input.html", encoding: .utf8),
    groupingContent: String(contentsOfFile: root + "/spec/grouping-content.html", encoding: .utf8))
}
