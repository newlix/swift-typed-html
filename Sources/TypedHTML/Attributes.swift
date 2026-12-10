/// An attribute TypedHTML has no parameter for, written after the typed ones: `Attribute(name: "hx-swap-oob", value:
/// "true")`, or with no value, the bare name. The name is a literal; one TypedHTML types on the element, or any
/// `aria-*`, `role`, `data-*` (`dataset:`) or event handler, traps where the element is made (decision 28), so it is not a second
/// way to write what a parameter writes.
public struct Attribute: Sendable {
  let name: StaticString
  let value: String?

  /// Traps on a name the HTML syntax does not allow in an attribute, or one with an ASCII capital, which the parser
  /// lowers: the literal is the bug. SVG's names with capitals (`pathLength`) are written lowercase too, the one
  /// spelling: the HTML parser gives an SVG element's attribute its capitals back (parsing.html, "adjust SVG
  /// attributes"), so both spellings make the same attribute.
  public init(
    name: StaticString, value: String?, fileID: StaticString = #fileID, line: UInt = #line
  ) {
    let text = name.description
    let site = CallSite(fileID: fileID, line: line)
    site.require(
      !text.isEmpty
        && text.utf8.allSatisfy { $0 > 0x20 && $0 != 0x7F && !forbiddenInName.contains($0) },
      "Attribute name \"\(text)\": a name holds no space, quote, \">\", \"/\" or \"=\"; write it as the parser reads it"
    )
    site.require(
      !text.utf8.contains(where: isASCIIUpper),
      "Attribute name \"\(text)\": the HTML parser lowers a name (and gives SVG's its capitals back): write it as \"\(text.lowercased())\""
    )
    self.name = name
    self.value = value
  }

  func render<Writer: AttributeWriter & ~Copyable>(into writer: inout Writer) {
    if let value {
      writer.attribute(name, value)
    } else {
      writer.boolean(name, true)
    }
  }
}

/// A custom data attribute, written `data-<name>`: `DataAttribute(name: "plan", value: "pro")`. The name is a literal
/// without the prefix.
public struct DataAttribute: Sendable {
  let name: StaticString
  let value: String

  /// Traps on a name a data attribute cannot carry (dom.html, "custom data attribute": no ASCII capital, XML-compatible):
  /// it takes lowercase ASCII letters, digits, `-`, `_` and `.`; the literal is the bug.
  public init(
    name: StaticString, value: String, fileID: StaticString = #fileID, line: UInt = #line
  ) {
    let text = name.description
    CallSite(fileID: fileID, line: line).require(
      !text.isEmpty && !text.hasPrefix("data-")
        && text.utf8.allSatisfy {
          isASCIILower($0) || ($0 >= 0x30 && $0 <= 0x39) || $0 == 0x2D || $0 == 0x5F || $0 == 0x2E
        },
      "DataAttribute name \"\(text)\": give the part after data-, in lowercase ASCII letters, digits, \"-\", \"_\" or \".\""
    )
    self.name = name
    self.value = value
  }

  func render<Writer: AttributeWriter & ~Copyable>(into writer: inout Writer) {
    writer.dataAttribute(name, value)
  }
}

/// Traps on an `attributes:` or `dataset:` entry that writes what a parameter types or what is refused everywhere, and
/// on one name given twice (decision 28). Each generated init calls it with the attributes the index lists on its
/// element, every one of which is typed or left out by a decision, and `typedGlobalAttributeNames`; an SVG element
/// with its own.
func checkUntyped(
  _ attributes: [Attribute], dataset: [DataAttribute], element: StaticString, typed: Set<String>,
  globals: Set<String>, aria: Bool, at site: CallSite
) {
  var names: Set<String> = []
  for attribute in attributes {
    let name = attribute.name.description
    site.require(
      names.insert(name).inserted, "\(element)'s attributes give \(name) twice: give it once")
    // An SVG name with capitals the element types, given lowercase: the parser makes it the typed one.
    if let svgName = typed.first(where: { $0 != name && $0.lowercased() == name }) {
      site.fail(
        "\(element)'s attributes give \(name), which the HTML parser reads as SVG's \(svgName): pass it as \(svgName):"
      )
    }
    site.require(
      !typed.contains(name) && !globals.contains(name),
      "\(element)'s attributes give \(name), which TypedHTML decides for \(element): pass it as the init's parameter (DESIGN.md says why one it lacks is left out)"
    )
    site.require(
      !name.hasPrefix("aria-") && name != "role",
      aria
        ? "\(element)'s attributes give \(name): pass it as role: or aria: ARIA(…)"
        : "\(element)'s attributes give \(name), but ARIA in HTML allows \(element) no role or aria-* attribute"
    )
    site.require(
      !hxAttributeNames.contains(name),
      "\(element)'s attributes give \(name): pass it as hx: Hx(…)")
    site.require(
      !name.hasPrefix("data-"),
      "\(element)'s attributes give \(name): pass it as dataset: [DataAttribute(name:value:)]")
    site.require(
      !isEventHandler(name),
      "\(element)'s attributes give \(name), an event handler, which runs inline script: use htmx (hx:) or a Script file"
    )
  }
  var dataNames: Set<String> = []
  for attribute in dataset {
    let name = attribute.name.description
    site.require(
      dataNames.insert(name).inserted, "\(element)'s dataset gives data-\(name) twice: give it once"
    )
    site.require(
      !hxAttributeNames.contains(name) && !name.hasPrefix("hx-on"),
      "\(element)'s dataset gives data-\(name), which htmx reads as \(name): pass it as hx: Hx(…)")
  }
}

/// `on` and letters (`onclick`), or htmx's `hx-on:`, `hx-on-` and `hx-on::`, each a script run inline.
private func isEventHandler(_ name: String) -> Bool {
  if name.hasPrefix("hx-on") { return true }
  guard name.hasPrefix("on") else { return false }
  return name.utf8.dropFirst(2).allSatisfy(isASCIILower)
}

/// What the HTML syntax refuses in an attribute's name beside controls and spaces: `"`, `'`, `>`, `/`, `=`; and `<`,
/// which no name needs.
private let forbiddenInName: Set<UInt8> = [0x22, 0x27, 0x3E, 0x2F, 0x3D, 0x3C]

private func isASCIIUpper(_ byte: UInt8) -> Bool {
  byte >= 0x41 && byte <= 0x5A
}

private func isASCIILower(_ byte: UInt8) -> Bool {
  byte >= 0x61 && byte <= 0x7A
}
