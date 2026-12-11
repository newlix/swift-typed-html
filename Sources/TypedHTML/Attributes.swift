public struct Attribute: Sendable {
  let name: StaticString
  let value: String?

  /// Traps on a name the HTML syntax refuses or with an ASCII capital, SVG's (`pathLength`) included: parsing.html's
  /// "adjust SVG attributes" gives them back, so lowercase is the one spelling.
  public init(
    name: StaticString, value: String?, fileID: StaticString = #fileID, line: UInt = #line
  ) {
    let text = name.description
    let site = CallSite(fileID: fileID, line: line)
    site.require(
      isAttributeNameSyntax(text),
      "Attribute name \"\(text)\": a name holds no space, quote, \">\", \"/\" or \"=\"; write it as the parser reads it"
    )
    site.require(
      !text.utf8.contains(where: isASCIIUpper),
      "Attribute name \"\(text)\": the HTML parser lowers a name (and gives SVG's its capitals back): write it as \"\(text.lowercased())\""
    )
    self.name = name
    self.value = value
  }

  /// Decision 45.
  @available(
    *, unavailable,
    message:
      "an attribute's name is a literal (a StaticString): write it in the call, as Attribute(name: \"hx-swap-oob\", value: …)"
  )
  public init(name: String, value: String?, fileID: StaticString = #fileID, line: UInt = #line) {
    fatalError("unavailable")
  }

  func render<Writer: AttributeWriter & ~Copyable>(into writer: inout Writer) {
    if let value {
      writer.attribute(name, value)
    } else {
      writer.boolean(name, true)
    }
  }
}

public struct DataAttribute: Sendable {
  let name: StaticString
  let value: String

  /// Traps on a name outside dom.html's "custom data attribute" names, restricted to ASCII.
  public init(
    name: StaticString, value: String, fileID: StaticString = #fileID, line: UInt = #line
  ) {
    let text = name.description
    CallSite(fileID: fileID, line: line).require(
      isDataAttributeName(text),
      "DataAttribute name \"\(text)\": give the part after data-, in lowercase ASCII letters, digits, \"-\", \"_\" or \".\""
    )
    self.name = name
    self.value = value
  }

  /// Traps on the name as `init(name:value:)` does, and on words empty or whitespace (decision 42).
  public init(name: StaticString, value: Words, fileID: StaticString = #fileID, line: UInt = #line)
  {
    self.init(name: name, value: value.text, fileID: fileID, line: line)
    value.check(at: CallSite(fileID: fileID, line: line))
  }

  /// Decision 45.
  @available(
    *, unavailable,
    message:
      "a data attribute's name is a literal (a StaticString): write it in the call, or make the value a type of the kit's own that names it"
  )
  public init(name: String, value: String, fileID: StaticString = #fileID, line: UInt = #line) {
    fatalError("unavailable")
  }

  func render<Writer: AttributeWriter & ~Copyable>(into writer: inout Writer) {
    writer.dataAttribute(name, value)
  }
}

/// Decision 28. `typed` and `globals`: each name a parameter writes or a decision leaves out, with the fix its trap
/// names. `ariaRefusal`: nil when the element takes `aria:`, else why it takes no role or aria-*; `hx`: whether it
/// takes `hx:`, so no fix names a parameter the element lacks.
func checkUntyped(
  _ attributes: [Attribute], dataset: [DataAttribute], element: StaticString,
  typed: [String: String], globals: [String: String], ariaRefusal: StaticString?, hx: Bool,
  at site: CallSite
) {
  var names: Set<String> = []
  for attribute in attributes {
    let name = attribute.name.description
    site.require(
      names.insert(name).inserted, "\(element)'s attributes give \(name) twice: give it once")
    if let svgName = typed.keys.first(where: { $0 != name && $0.lowercased() == name }) {
      site.fail(
        "\(element)'s attributes give \(name), which the HTML parser reads as SVG's \(svgName): pass it as \(svgName):"
      )
    }
    if let fix = typed[name] ?? globals[name] {
      site.fail(
        "\(element)'s attributes give \(name), which TypedHTML decides for \(element): \(fix)")
    }
    site.require(
      !name.hasPrefix("aria-") && name != "role",
      ariaRefusal.map { "\(element)'s attributes give \(name), but \($0)" }
        ?? "\(element)'s attributes give \(name): pass it as role: or aria: ARIA(…)")
    site.require(
      !hxAttributeNames.contains(name),
      hx
        ? "\(element)'s attributes give \(name): pass it as hx: Hx(…)"
        : "\(element)'s attributes give \(name), but \(element) takes no htmx attributes")
    site.require(
      !name.hasPrefix("data-"),
      "\(element)'s attributes give \(name): pass it as dataset: [DataAttribute(name:value:)]")
    site.require(
      !isEventHandler(name),
      "\(element)'s attributes give \(name), an event handler, which runs inline script: "
        + (hx ? "use htmx (hx:) or a Script file" : "use a Script file"))
  }
  var dataNames: Set<String> = []
  for attribute in dataset {
    let name = attribute.name.description
    site.require(
      dataNames.insert(name).inserted, "\(element)'s dataset gives data-\(name) twice: give it once"
    )
    site.require(
      !hxAttributeNames.contains(name) && !name.hasPrefix("hx-on"),
      "\(element)'s dataset gives data-\(name), which htmx reads as \(name)"
        + (hx ? ": pass it as hx: Hx(…)" : ", but \(element) takes no htmx attributes"))
  }
}

func isAttributeNameSyntax(_ text: String) -> Bool {
  !text.isEmpty
    && text.utf8.allSatisfy { $0 > 0x20 && $0 != 0x7F && !forbiddenInName.contains($0) }
}

/// dom.html's custom data attribute names after `data-`, restricted to ASCII.
func isDataAttributeName(_ text: String) -> Bool {
  !text.isEmpty && !text.hasPrefix("data-")
    && text.utf8.allSatisfy {
      isASCIILower($0) || isASCIIDigit($0) || $0 == 0x2D || $0 == 0x5F || $0 == 0x2E
    }
}

private func isEventHandler(_ name: String) -> Bool {
  if name.hasPrefix("hx-on") { return true }
  guard name.hasPrefix("on") else { return false }
  return name.utf8.dropFirst(2).allSatisfy(isASCIILower)
}

/// The syntax refuses all but `<`, which no name needs.
private let forbiddenInName: Set<UInt8> = [0x22, 0x27, 0x3E, 0x2F, 0x3D, 0x3C]
