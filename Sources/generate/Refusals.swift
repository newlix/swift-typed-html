/// Decision 45: beside an init, unavailable inits each matching one common mistake, so the compiler's first error is
/// the message naming the fix.
struct RefusedInit {
  let parameters: [String]
  let message: String
}

/// A parameter is written `label: Type` or `label: Type = default`.
private func components(of parameter: String) -> (label: String, type: String, required: Bool) {
  let label = parameter.prefix { $0 != ":" }
  let rest = parameter.dropFirst(label.count + 2)
  let type = rest.components(separatedBy: " = ")[0]
  return (String(label), type, !rest.contains(" = "))
}

/// A `String` given where a type made from a literal is taken (decision 6's values), or a `Double` where a length
/// says its unit (decision 30): the parameter typed as what was given.
func valueRefusals(_ parameters: [String]) -> [RefusedInit] {
  parameters.enumerated().compactMap { index, parameter in
    let (label, type, _) = components(of: parameter)
    let base = type.hasSuffix("?") ? String(type.dropLast()) : type
    guard
      let (given, message) = valueMessage(
        label: label.replacingOccurrences(of: "`", with: ""), type: base)
    else { return nil }
    var refused = parameters
    refused[index] = "\(label): \(given)"
    return RefusedInit(parameters: refused, message: message)
  }
}

private func valueMessage(label: String, type: String) -> (given: String, message: String)? {
  switch type {
  case "ID":
    (
      "String",
      #"\#(label) takes an ID, not a String: pass along the ID the value was made as, or write "\(text)" for a String known to be one token"#
    )
  case "[ID]":
    (
      "[String]",
      #"\#(label) takes [ID], not [String]: pass along the IDs the values were made as, or write "\(text)" for each String known to be one token"#
    )
  case "[Class]":
    (
      "[String]",
      #"\#(label) takes [Class], not [String]: write each class as a literal, as ["card"]; a class chosen at run time is a switch over literals"#
    )
  case "Words":
    (
      "String",
      #"\#(label) takes Words, not a String: pass along the Words the text was made as, or write "\(text)" for a String known never to be empty"#
    )
  case "LanguageTag":
    (
      "String",
      #"\#(label) takes a LanguageTag, not a String: write it as a literal, as "en", or "\(text)" for a String known to be a language tag"#
    )
  case "URLValue":
    (
      "String",
      #"\#(label) takes a URLValue, not a String: write URLValue(text) for a URL made at run time"#
    )
  case "FormName":
    (
      "String",
      #"\#(label) takes a FormName, not a String: write FormName(id) for the name an ID spells, or "\(text)""#
    )
  case "SVGLength":
    (
      "Double",
      #"\#(label) takes an SVGLength, not a Double: write .number(x), .em(x) or .percent(x)"#
    )
  default: nil
  }
}

/// A required parameter left out. A required `String` is left to the compiler's "missing argument for parameter",
/// whose fix is plain.
func requiredRefusals(of typeName: String, parameters: [String]) throws -> [RefusedInit] {
  try parameters.enumerated().compactMap { index, parameter in
    let (label, type, required) = components(of: parameter)
    guard required && type != "String" else { return nil }
    var refused = parameters
    refused.remove(at: index)
    return RefusedInit(
      parameters: refused, message: "\(typeName) requires \(label): \(try phrase(type))")
  }
}

/// A field given another kind of node, and flow content where a field takes phrasing and headings.
func fieldRefusals(
  of typeName: String, parameters: [String], fields: [Field], elementKinds: Set<String>
) throws -> [RefusedInit] {
  try parameters.enumerated().compactMap { index, parameter in
    let (label, type, _) = components(of: parameter)
    guard fields.contains(where: { identifier($0.label) == label }) else { return nil }
    var refused = parameters
    if type == "[any PhrasingOrHeading]" {
      refused[index] = "\(label): [any Flow]"
      return RefusedInit(
        parameters: refused,
        message:
          "\(typeName) takes Phrasing and Heading children: put a Flow element beside the \(typeName), or use Span"
      )
    }
    let optional = type.hasSuffix("?") ? String(type.dropLast()) : type
    let list = optional.hasPrefix("[")
    let element = list ? String(optional.dropFirst().dropLast()) : optional
    guard elementKinds.contains(element) else { return nil }
    refused[index] = "\(label): \(list ? "[any Node]" : "any Node")"
    let message =
      list
      ? "\(typeName) takes \(label): \(optional), each \(try phrase(element))"
      : "\(typeName) takes \(label): \(try phrase(element))"
    return RefusedInit(parameters: refused, message: message)
  }
}

/// Content given without its label, as `P("Hello")` or `Button("Save")`, where the compiler names the first defaulted
/// parameter's label (`id:`). `content` is the parameter that holds it, nil for an element of none. One argument at
/// least, so a call of none still gets the missing parameter's refusal.
func unlabeledRefusal(of typeName: String, content: String?) -> RefusedInit? {
  guard let content else { return nil }
  let (label, type, _) = components(of: content)
  let example =
    type == "String" ? #"\#(label): "…""# : type.hasPrefix("[") ? "\(label): [...]" : "\(label): …"
  return RefusedInit(
    parameters: ["_ first: any Node", "_ rest: any Node..."],
    message: "\(typeName) takes its \(label) labeled: write \(typeName)(\(example))")
}

/// How a value of each type a refusal names is written; a type with none stops the generator, so a new required
/// parameter or field comes with its phrase.
private func phrase(_ type: String) throws -> String {
  let phrases = [
    "Alt": #".text("what it shows"), or .decorative for an image that adds nothing"#,
    "Words": #"words that name it, as "Settings""#,
    "LanguageTag": #"the language's tag, as "en""#,
    "URLValue": #"its URL, as "/app.js", or URLValue(text)"#,
    "DlGroups": ".bare([DlGroup(term:detail:)]), or .divs([DlDiv(group:)])",
    "TableRows": ".rows([Tr(cells: [...])]), or .bodies([Tbody(rows: [...])])",
    "MediaResource": #".src("…"), or .sources([MediaSource(src: "…")])"#,
    "DlGroup": "DlGroup(term:detail:)",
    "Summary": "Summary(children: [...]), the line that opens it",
    "Head": #"Head(title: "…", children: [...])"#,
    "Body": "Body(children: [...])",
    "Img": "Img(alt:src:), shown where no source fits",
    "Rt": "Rt(children: [...])",
    "any Heading": "one of H1 to H6",
    "Li": "Li(children: [...])",
    "Tr": "Tr(cells: [...])",
    "any TableCell": "Td(children: [...]), or Th(children: [...]) for a header",
    "any SelectOption": #"Option(text: "…"), Optgroup(label:options:) or Hr()"#,
    "Option": #"Option(text: "…")"#,
    "ImageSource": #"ImageSource(srcset: "…")"#,
    "Track": #"Track(src: "…")"#,
    "Colgroup": "Colgroup(cols: [...])",
    "Col": "Col()",
    "Caption": "Caption(children: [...])",
    "Thead": "Thead(rows: [...])",
    "Tfoot": "Tfoot(rows: [...])",
    "Legend": "Legend(children: [...])",
    "P": "P(children: [...])",
  ]
  guard let phrase = phrases[type] else {
    throw SpecError(
      description: "no phrase for \(type): add how one is written to Refusals.swift's phrases")
  }
  return phrase
}

/// The source of a refused init, which takes the caller's line as the one it stands for does.
func refusedInitSource(_ refusal: RefusedInit) -> String {
  var out = "\n  @available(*, unavailable, message: \(swiftLiteral(refusal.message)))\n"
  out += "  public init(\n"
  out += (refusal.parameters + initLocation).map { "    \($0)" }.joined(separator: ",\n")
  out += "\n  ) {\n    fatalError(\"unavailable\")\n  }\n"
  return out
}

/// A keyword enum given a `String` literal.
func keywordLiteralRefusal(enumName: String, firstCase: String, firstKeyword: String) -> String {
  let message =
    "\(enumName) is an enum of its keywords, not a String: write the case, as .\(firstCase) for \"\(firstKeyword)\""
  var out = "\n@available(*, unavailable, message: \(swiftLiteral(message)))\n"
  out += "extension \(enumName): ExpressibleByStringLiteral {\n"
  out += "  public init(stringLiteral value: String) {\n    fatalError(\"unavailable\")\n  }\n}\n"
  return out
}

let svgRefusalsPath = "Sources/TypedHTML/SVGRefusals.generated.swift"

/// The value refusals of SVG's hand-written elements (decision 30), from each init's parameters in SVG.swift.
func svgRefusalsSource(svg: String) throws -> String {
  var out = "// Code generated by swift run generate. DO NOT EDIT.\n"
  out += "// From Sources/TypedHTML/SVG.swift's inits: DESIGN.md decision 45's value refusals.\n"
  var type: String?
  var signature: String?
  for line in svg.split(separator: "\n") {
    if line.hasPrefix("public struct ") {
      type =
        line.contains("WalkedNode")
        ? String(line.dropFirst("public struct ".count).prefix { $0 != ":" }) : nil
    }
    if type != nil && line.hasPrefix("  public init(") { signature = "" }
    guard let collected = signature.map({ $0 + line.trimmingCharacters(in: .whitespaces) }),
      let type
    else { continue }
    guard collected.hasSuffix("{") else {
      signature = collected
      continue
    }
    signature = nil
    let inside = collected.dropFirst("public init(".count).dropLast(") {".count)
    let parameters = inside.components(separatedBy: ",").map {
      $0.trimmingCharacters(in: .whitespaces)
    }
    .filter { !$0.isEmpty && !$0.hasPrefix("fileID:") && !$0.hasPrefix("line:") }
    for parameter in parameters where !parameter.contains(": ") || parameter.contains("(") {
      throw SpecError(
        description:
          "SVG.swift: \(type)'s init parameter \(parameter) is not label: Type [= default] without parentheses: extend svgRefusalsSource"
      )
    }
    let refusals = valueRefusals(parameters)
    guard !refusals.isEmpty else { continue }
    out += "\nextension \(type) {"
    for refusal in refusals {
      out += refusedInitSource(refusal)
    }
    out += "}\n"
  }
  return out
}

let initLocation = ["fileID: StaticString = #fileID", "line: UInt = #line"]
