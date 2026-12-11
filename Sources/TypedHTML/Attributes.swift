internal import AttributeRules

public struct Attribute: Sendable {
  let name: StaticString
  let value: String?

  /// Traps on a name the HTML syntax refuses or with an ASCII capital, SVG's (`pathLength`) included: parsing.html's
  /// "adjust SVG attributes" gives them back, so lowercase is the one spelling.
  public init(
    name: StaticString, value: String?, fileID: StaticString = #fileID, line: UInt = #line
  ) {
    if let refusal = attributeNameRefusal(name.description) {
      CallSite(fileID: fileID, line: line).fail(refusal)
    }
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
    if let refusal = dataAttributeNameRefusal(name.description) {
      CallSite(fileID: fileID, line: line).fail(refusal)
    }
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

/// Decision 28: what `element`'s `attributes:` and `dataset:` refuse, named by its type, each name the rule
/// `typedhtml-lint` applies to a literal, then a name given twice.
func checkUntyped(
  _ attributes: [Attribute], dataset: [DataAttribute], element: StaticString, at site: CallSite
) {
  var names: Set<String> = []
  for attribute in attributes {
    let name = attribute.name.description
    site.require(
      names.insert(name).inserted, "\(element)'s attributes give \(name) twice: give it once")
    if let refusal = attributeRefusal(name, element: element.description) {
      site.fail(refusal)
    }
  }
  var dataNames: Set<String> = []
  for attribute in dataset {
    let name = attribute.name.description
    site.require(
      dataNames.insert(name).inserted, "\(element)'s dataset gives data-\(name) twice: give it once"
    )
    if let refusal = datasetRefusal(name, element: element.description) {
      site.fail(refusal)
    }
  }
}
