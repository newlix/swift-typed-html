// Decision 40's rules over a consumer's sources, which a run given a target applies: a node the page check cannot see,
// and a literal TypedHTML would trap on at the first render, refused by the build.

/// The conformance and literal refusals of one file.
func consumerFindings(_ tokens: [Token]) -> [Finding] {
  (conformanceFindings(tokens) + literalFindings(tokens)).sorted { $0.line < $1.line }
}

/// The protocols a site's own type takes only through a part: a node of its own renders what `check()` cannot see
/// (decision 36 lets it pass).
private let nodeProtocols: Set<String> = [
  "Node", "Metadata", "Flow", "PhrasingOrHeading", "Phrasing", "Heading",
]

private let declarationKeywords: Set<String> = ["struct", "enum", "class", "actor", "extension"]

/// The words after `class` that make it a modifier, not a declaration.
private let notTypeNames: Set<String> = [
  "func", "var", "let", "subscript", "init", "deinit", "typealias", "case", "static", "final",
]

/// A declaration's inheritance clause, from its `:` to its `{` or `where`, naming one of `nodeProtocols` (written bare
/// or as `TypedHTML.<name>`); a generic parameter's constraint (`List<Item: Flow>`) is not the type's conformance.
private func conformanceFindings(_ tokens: [Token]) -> [Finding] {
  var found: [Finding] = []
  for (index, keyword) in tokens.enumerated()
  where keyword.kind == .word && declarationKeywords.contains(keyword.text)
    && (index == 0 || tokens[index - 1].text != ".")
  {
    var position = index + 1
    guard position < tokens.count, tokens[position].kind == .word,
      !notTypeNames.contains(tokens[position].text)
    else { continue }
    var name = tokens[position].text
    position += 1
    while position + 1 < tokens.count, tokens[position].text == ".",
      tokens[position + 1].kind == .word
    {
      name += "." + tokens[position + 1].text
      position += 2
    }
    position = afterAngles(from: position, in: tokens)
    guard position < tokens.count, tokens[position].text == ":" else { continue }
    position += 1
    while position < tokens.count, !["{", "where"].contains(tokens[position].text) {
      let word = tokens[position]
      let qualified =
        position >= 2 && tokens[position - 1].text == "."
        && tokens[position - 2].text == "TypedHTML"
      if word.kind == .word, nodeProtocols.contains(word.text),
        tokens[position - 1].text != "." || qualified
      {
        found.append(
          Finding(
            rule: .consumer, line: keyword.line,
            text:
              "\(name) conforms to \(word.text), whose content check() cannot see: conform to FlowPart (or PhrasingPart) and give its content"
          ))
      }
      position = afterAngles(from: position + 1, in: tokens)
    }
  }
  return found
}

/// The position after a `<…>` starting at `position` (the lexer joins `>>` and `>:`'s neighbors into one symbol), or
/// `position` itself where none starts.
private func afterAngles(from position: Int, in tokens: [Token]) -> Int {
  guard position < tokens.count, tokens[position].kind == .symbol,
    tokens[position].text.hasPrefix("<")
  else { return position }
  var depth = 0
  var current = position
  while current < tokens.count {
    let token = tokens[current]
    if token.kind == .symbol {
      depth += token.text.filter { $0 == "<" }.count - token.text.filter { $0 == ">" }.count
    }
    current += 1
    if depth <= 0 { break }
  }
  return current
}

/// An open `(` or `[`: `callee` the name written before a `(`, `label` the argument label before a `[`.
private struct Open {
  let index: Int
  let callee: String?
  let label: String?
}

/// Plain string literals (no escape, no interpolation, one line) TypedHTML traps on at the first render: an element's
/// `id:` or a `class:` item empty or with whitespace, an `Attribute` or `DataAttribute` name it refuses. Where the
/// literal's place is not one of those forms it passes, as the page check lets pass what it cannot read (decision 36).
private func literalFindings(_ tokens: [Token]) -> [Finding] {
  var found: [Finding] = []
  var open: [Open] = []
  for (index, token) in tokens.enumerated() {
    if token.kind == .string {
      if let text = literalRefusal(at: index, in: tokens, open: open) {
        found.append(Finding(rule: .consumer, line: token.line, text: text))
      }
      continue
    }
    switch token.text {
    case "(":
      open.append(Open(index: index, callee: callee(before: index, in: tokens), label: nil))
    case "[":
      let label =
        index >= 2 && tokens[index - 1].text == ":" ? tokens[index - 2].text : nil
      open.append(Open(index: index, callee: nil, label: label))
    case ")", "]":
      _ = open.popLast()
    default:
      break
    }
  }
  return found
}

/// The name a call's `(` at `index` follows: a word not after a `.`, or after `TypedHTML.`.
private func callee(before index: Int, in tokens: [Token]) -> String? {
  guard index >= 1, tokens[index - 1].kind == .word else { return nil }
  guard index >= 2, tokens[index - 2].text == "." else { return tokens[index - 1].text }
  return index >= 3 && tokens[index - 3].text == "TypedHTML" ? tokens[index - 1].text : nil
}

/// Whether the call whose `(` is at `index` stands as an item of the list around it: a `[` or `,` before its name.
private func isListItem(call index: Int, in tokens: [Token]) -> Bool {
  let before = index >= 2 && tokens[index - 2].text == "." ? index - 4 : index - 2
  return before >= 0 && ["[", ","].contains(tokens[before].text)
}

private func literalRefusal(at index: Int, in tokens: [Token], open: [Open]) -> String? {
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
    && !isToken(text):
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
      !isToken(text)
    else { return nil }
    return
      "Class \"\(text)\": a Class is one class name; write each as its own value, as in [\"card\", \"wide\"]"
  }
}

/// Not empty and without the ASCII whitespace `ID` and `Class` refuse.
private func isToken(_ text: String) -> Bool {
  !text.isEmpty && !text.utf8.contains { [0x20, 0x09, 0x0A, 0x0C, 0x0D].contains($0) }
}

/// `DataAttribute.init`'s trap.
private func dataAttributeRefusal(_ name: String) -> String? {
  let valid =
    !name.isEmpty && !name.hasPrefix("data-")
    && name.utf8.allSatisfy {
      (0x61...0x7A).contains($0) || (0x30...0x39).contains($0) || [0x2D, 0x5F, 0x2E].contains($0)
    }
  return valid
    ? nil
    : "DataAttribute name \"\(name)\": give the part after data-, in lowercase ASCII letters, digits, \"-\", \"_\" or \".\""
}

/// `Attribute.init`'s traps, then those of `element`'s `attributes:` (TypedHTML's `checkUntyped`) in its order. With no
/// element read (`nil`, or a site's own part), only what every element refuses.
private func attributeRefusal(_ name: String, element: String?) -> String? {
  if name.isEmpty
    || name.utf8.contains(where: { $0 <= 0x20 || $0 == 0x7F || forbiddenInName.contains($0) })
  {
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
    return typed?.aria == false
      ? "\(who) give \(name), but ARIA in HTML allows \(element ?? "") no role or aria-* attribute"
      : "\(who) give \(name): pass it as role: or aria: ARIA(…)"
  }
  if hxAttributeNames.contains(name) {
    return "\(who) give \(name): pass it as hx: Hx(…)"
  }
  if name.hasPrefix("data-") {
    return "\(who) give \(name): pass it as dataset: [DataAttribute(name:value:)]"
  }
  if name.hasPrefix("hx-on")
    || (name.hasPrefix("on") && name.utf8.dropFirst(2).allSatisfy { (0x61...0x7A).contains($0) })
  {
    return
      "\(who) give \(name), an event handler, which runs inline script: use htmx (hx:) or a Script file"
  }
  return nil
}

/// What an element's `attributes:` refuses as typed: its own names, SVG's in their case, and the globals it takes.
/// Each name with the fix TypedHTML's trap names for it.
struct TypedAttributes: Sendable {
  let own: [String: String]
  let globals: [String: String]
  let aria: Bool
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
