import Foundation

/// Decision 38.
struct Addition {
  let name: String
  let need: String
}

let addedElements: [Addition] = []

let addedAttributes: [Addition] = [
  Addition(
    name: "command",
    need:
      "ciderui's console dialog: the page's button opens the dialog with no script (command=\"show-modal\", ciderui's reference/dialog)"
  ),
  Addition(
    name: "commandfor",
    need:
      "ciderui's console dialog: the button names the dialog it opens, an ID the page check holds to the page"
  ),
  Addition(
    name: "http-equiv",
    need: "ferry's home page reloads itself every few seconds (<meta http-equiv=\"refresh\">)"),
]

struct Emitted {
  let gomponentsElements: Set<String>
  let gomponentsAttributes: Set<String>

  var elements: Set<String> { gomponentsElements.union(addedElements.map(\.name)) }
  var attributes: Set<String> { gomponentsAttributes.union(addedAttributes.map(\.name)) }

  /// `Aria(name, v)` and `Data(name, v)` write a prefix (`aria-`, `data-`), which are `aria:` and `dataset:` here, so
  /// a name ending in `-` is no attribute.
  init(elementsSource: String, attributesSource: String) throws {
    gomponentsElements = Set(Self.names(calling: "g.El", in: elementsSource))
    gomponentsAttributes = Set(
      Self.names(calling: "g.Attr", in: attributesSource).filter { !$0.hasSuffix("-") })
    guard !gomponentsElements.isEmpty, !gomponentsAttributes.isEmpty else {
      throw SpecError(
        description:
          "spec/gomponents: no g.El(\"…\") or g.Attr(\"…\") call read: the Go source changed shape")
    }
  }

  static func names(calling function: String, in source: String) -> [String] {
    source.components(separatedBy: function + "(\"").dropFirst().compactMap { piece in
      piece.firstIndex(of: "\"").map { String(piece[..<$0]) }
    }
  }
}

func readEmitted(root: String) throws -> Emitted {
  try Emitted(
    elementsSource: String(
      contentsOfFile: root + "/spec/gomponents/html-elements.go.txt", encoding: .utf8),
    attributesSource: String(
      contentsOfFile: root + "/spec/gomponents/html-attributes.go.txt", encoding: .utf8))
}

func additionProblems(
  elements: [Addition], attributes: [Addition], emitted: Emitted, indexElements: Set<String>,
  indexAttributes: Set<String>, htmxReference: String
) -> [String] {
  var problems: [String] = []
  for addition in elements + attributes
  where addition.need.trimmingCharacters(in: .whitespaces).isEmpty {
    problems.append(
      "\(addition.name): no need written: name the site or part that needs it, and why")
  }
  for addition in elements {
    if emitted.gomponentsElements.contains(addition.name) {
      problems.append("element \(addition.name): gomponents has it: remove the addition")
    } else if !indexElements.contains(addition.name) {
      problems.append(
        "element \(addition.name): no row of spec/indices.html's elements table: correct the name")
    }
  }
  for addition in attributes {
    let name = addition.name
    let inHtmx = htmxReference.contains("/attributes/\(name)/\"><code>\(name)</code>")
    if emitted.gomponentsAttributes.contains(name) {
      problems.append("attribute \(name): gomponents has it: remove the addition")
    } else if name.hasPrefix("hx-") ? !inHtmx : !indexAttributes.contains(name) {
      problems.append(
        "attribute \(name): no row of spec/indices.html's attributes table or of htmx's reference: correct the name"
      )
    }
  }
  return problems
}
