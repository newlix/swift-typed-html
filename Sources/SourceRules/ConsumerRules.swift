// Decision 40's rules over a consumer's sources, which a run given a target applies: a node the page check cannot see,
// and a literal TypedHTML would trap on at the first render, refused by the build.

/// The conformance and literal refusals of one file. `declared` holds the type names the run's files declare, which
/// written bare are the site's own, not TypedHTML's.
func consumerFindings(_ tokens: [Token], declared: Set<String>) -> [Finding] {
  conformanceFindings(tokens, declared: declared) + literalFindings(tokens, declared: declared)
}

/// The names a run's files declare as a type or protocol of their own (an extension declares none).
func declaredTypeNames(_ tokens: [Token]) -> Set<String> {
  Set(declarations(in: tokens).filter { $0.keyword != "extension" }.map(\.name))
}

/// Each of `nodeProtocolNames` with the fix its refusal names: a node of a site's own renders what `check()` cannot
/// see (decision 36 lets it pass), so its content is a part's, or the elements a function returns.
package let nodeProtocolFixes: [String: String] = {
  let part = "conform to FlowPart (or PhrasingPart) and give its content"
  return [
    "Node": part, "Flow": part, "PhrasingOrHeading": part, "Phrasing": part,
    "Metadata":
      "build its elements in a function returning [any Metadata] and give them to Head(children:)",
    "Heading":
      "write a function that returns the H1…H6 element, its children a PhrasingPart if they repeat",
    "TableCell": "write a function that returns the Td or Th, and give it to Tr(cells:)",
    "SelectOption":
      "write a function that returns the Option, Optgroup or Hr, and give it to Select(options:)",
    "SVGContent":
      "write a function that returns the shapes, and give them to SVG(children:) or G(children:)",
  ]
}()

/// A declaration whose inheritance clause names one of `nodeProtocolFixes`' protocols, bare or as
/// `TypedHTML.<name>`: a protocol refining one too, as each type conforming to it would be a node.
private func conformanceFindings(_ tokens: [Token], declared: Set<String>) -> [Finding] {
  var found: [Finding] = []
  for declaration in declarations(in: tokens) {
    for written in declaration.inherited {
      guard let name = typedHTMLName(written, declared: declared),
        let fix = nodeProtocolFixes[name]
      else { continue }
      let verb = declaration.keyword == "protocol" ? "refines" : "conforms to"
      found.append(
        Finding(
          rule: .consumer, line: declaration.line,
          text: "\(declaration.name) \(verb) \(name), whose content check() cannot see: \(fix)"))
    }
  }
  return found
}

/// An open `(` or `[`: `callee` the name written before a `(`, `label` the argument label before a `[`.
private struct OpenBracket {
  let index: Int
  let callee: String?
  let label: String?
}

/// Plain string literals (no escape, no interpolation, one line) TypedHTML traps on at the first render: an element's
/// `id:` or a `class:` item empty or with whitespace, an `Attribute` or `DataAttribute` name it refuses. Where the
/// literal's place is not one of those forms it passes, as the page check lets pass what it cannot read (decision 36).
private func literalFindings(_ tokens: [Token], declared: Set<String>) -> [Finding] {
  var found: [Finding] = []
  var open: [OpenBracket] = []
  for (index, token) in tokens.enumerated() {
    guard token.isCode else {
      if token.kind == .string, let text = literalRefusal(at: index, in: tokens, open: open) {
        found.append(Finding(rule: .consumer, line: token.line, text: text))
      }
      continue
    }
    switch token.text {
    case "(":
      open.append(
        OpenBracket(
          index: index, callee: callee(before: index, in: tokens, declared: declared), label: nil))
    case "[":
      let label =
        index >= 2 && tokens[index - 1].text == ":" ? tokens[index - 2].text : nil
      open.append(OpenBracket(index: index, callee: nil, label: label))
    case ")", "]":
      _ = open.popLast()
    default:
      break
    }
  }
  return found
}

/// TypedHTML's type a call's `(` at `index` follows: a word not after a `.` that the site does not declare
/// (`declared`), or one after `TypedHTML.`.
private func callee(before index: Int, in tokens: [Token], declared: Set<String>) -> String? {
  guard index >= 1, tokens[index - 1].kind == .word else { return nil }
  guard index >= 2, tokens[index - 2].text == "." else {
    return typedHTMLName(tokens[index - 1].text, declared: declared)
  }
  return index >= 3 && tokens[index - 3].text == "TypedHTML" ? tokens[index - 1].text : nil
}

/// Whether the call whose `(` is at `index` stands as an item of the list around it: a `[` or `,` before its name.
private func isListItem(call index: Int, in tokens: [Token]) -> Bool {
  let before = index >= 2 && tokens[index - 2].text == "." ? index - 4 : index - 2
  return before >= 0 && ["[", ","].contains(tokens[before].text)
}

private func literalRefusal(at index: Int, in tokens: [Token], open: [OpenBracket]) -> String? {
  let text = tokens[index].text
  guard !text.contains("\\"), !text.contains("\n"), index >= 3, index + 1 < tokens.count,
    let top = open.last
  else { return nil }
  let previous = tokens[index - 1].text
  let next = tokens[index + 1].text
  let isArgument =
    previous == ":" && ["(", ","].contains(tokens[index - 3].text) && [",", ")"].contains(next)
  switch tokens[index - 2].text {
  case "id"
  where isArgument && top.label == nil && elementTypeNames.contains(top.callee ?? "")
    && !isOneToken(text):
    return
      "ID \"\(text)\": an id is one token, not empty and without whitespace; write it as one word such as \"email-field\""
  case "name" where isArgument && tokens[index - 3].text == "(" && next == ",":
    if top.callee == "DataAttribute" {
      return dataAttributeRefusal(text)
    }
    guard top.callee == "Attribute" else { return nil }
    let list = open.count >= 3 ? open[open.count - 2] : nil
    let element =
      list?.label == "attributes" && isListItem(call: top.index, in: tokens)
      ? open[open.count - 3].callee : nil
    return attributeRefusal(text, element: element)
  default:
    guard top.label == "class", ["[", ","].contains(previous), [",", "]"].contains(next),
      open.count >= 2, elementTypeNames.contains(open[open.count - 2].callee ?? ""),
      !isOneToken(text)
    else { return nil }
    return
      "Class \"\(text)\": a Class is one class name; write each as its own value, as in [\"card\", \"wide\"]"
  }
}

/// Not empty and without the ASCII whitespace `ID` and `Class` refuse (TypedHTML's `isOneToken`).
package func isOneToken(_ text: String) -> Bool {
  !text.isEmpty && !text.utf8.contains { [0x20, 0x09, 0x0A, 0x0C, 0x0D].contains($0) }
}

/// What `DataAttribute.init` takes (TypedHTML's `isDataAttributeName`).
package func isDataAttributeName(_ name: String) -> Bool {
  !name.isEmpty && !name.hasPrefix("data-")
    && name.utf8.allSatisfy {
      (0x61...0x7A).contains($0) || (0x30...0x39).contains($0) || [0x2D, 0x5F, 0x2E].contains($0)
    }
}

/// What the HTML syntax takes as a name, which `Attribute.init` requires (TypedHTML's `isAttributeNameSyntax`).
package func isAttributeNameSyntax(_ name: String) -> Bool {
  !name.isEmpty && name.utf8.allSatisfy { $0 > 0x20 && $0 != 0x7F && !forbiddenInName.contains($0) }
}

private func dataAttributeRefusal(_ name: String) -> String? {
  isDataAttributeName(name)
    ? nil
    : "DataAttribute name \"\(name)\": give the part after data-, in lowercase ASCII letters, digits, \"-\", \"_\" or \".\""
}

/// `Attribute.init`'s traps, then those of `element`'s `attributes:` (TypedHTML's `checkUntyped`) in its order. With no
/// element read (`nil`, or a site's own part), only what every element refuses.
private func attributeRefusal(_ name: String, element: String?) -> String? {
  if !isAttributeNameSyntax(name) {
    return
      "Attribute name \"\(name)\": a name holds no space, quote, \">\", \"/\" or \"=\"; write it as the parser reads it"
  }
  if name.utf8.contains(where: { (0x41...0x5A).contains($0) }) {
    return
      "Attribute name \"\(name)\": the HTML parser lowers a name (and gives SVG's its capitals back): write it as \"\(name.lowercased())\""
  }
  let typed = element.flatMap { typedAttributes[$0] }
  let who = typed == nil ? "an element's attributes" : "\(element ?? "")'s attributes"
  if let typed, let element {
    if let svgName = typed.own.keys.first(where: { $0 != name && $0.lowercased() == name }) {
      return
        "\(who) give \(name), which the HTML parser reads as SVG's \(svgName): pass it as \(svgName):"
    }
    if let fix = typed.own[name] ?? typed.globals[name] {
      return "\(who) give \(name), which TypedHTML decides for \(element): \(fix)"
    }
  } else if let fix = typedByEveryElement[name] {
    return "\(who) give \(name), which TypedHTML decides for every element: \(fix)"
  }
  if name.hasPrefix("aria-") || name == "role" {
    return typed?.ariaRefusal.map { "\(who) give \(name), but \($0)" }
      ?? "\(who) give \(name): pass it as role: or aria: ARIA(…)"
  }
  // An element not read is taken to take `hx:`, as most do.
  let takesHx = typed?.takesHx ?? true
  if hxAttributeNames.contains(name) {
    return takesHx
      ? "\(who) give \(name): pass it as hx: Hx(…)"
      : "\(who) give \(name), but \(element ?? "") takes no htmx attributes"
  }
  if name.hasPrefix("data-") {
    return "\(who) give \(name): pass it as dataset: [DataAttribute(name:value:)]"
  }
  if name.hasPrefix("hx-on")
    || (name.hasPrefix("on") && name.utf8.dropFirst(2).allSatisfy { (0x61...0x7A).contains($0) })
  {
    return "\(who) give \(name), an event handler, which runs inline script: "
      + (takesHx ? "use htmx (hx:) or a Script file" : "use a Script file")
  }
  return nil
}

/// What an element's `attributes:` refuses as typed: its own names, SVG's in their case, and the globals it takes.
/// Each name with the fix TypedHTML's trap names for it. `ariaRefusal`: nil when it takes `aria:`, else why it takes
/// no role or aria-*.
struct TypedAttributes: Sendable {
  let own: [String: String]
  let globals: [String: String]
  let ariaRefusal: String?
  let takesHx: Bool
}

/// The names every element refuses, with HTML's fix for each.
private let typedByEveryElement: [String: String] = {
  let names =
    typedAttributes.values.map { Set($0.own.keys).union($0.globals.keys) }
    .reduce(nil as Set<String>?) { $0?.intersection($1) ?? $1 } ?? []
  return htmlTypedGlobals.filter { names.contains($0.key) }
}()

/// The syntax refuses all but `<`, which no name needs.
private let forbiddenInName: Set<UInt8> = [0x22, 0x27, 0x3E, 0x2F, 0x3D, 0x3C]
