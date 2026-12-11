internal import AttributeRules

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
  case "id" where isArgument && top.label == nil && elementTypeNames.contains(top.callee ?? ""):
    return idRefusal(text)
  case "name" where isArgument && tokens[index - 3].text == "(" && next == ",":
    if top.callee == "DataAttribute" {
      return dataAttributeNameRefusal(text)
    }
    guard top.callee == "Attribute" else { return nil }
    let list = open.count >= 3 ? open[open.count - 2] : nil
    let element =
      list?.label == "attributes" && isListItem(call: top.index, in: tokens)
      ? open[open.count - 3].callee : nil
    return attributeNameRefusal(text) ?? attributeRefusal(text, element: element)
  default:
    guard top.label == "class", ["[", ","].contains(previous), [",", "]"].contains(next),
      open.count >= 2, elementTypeNames.contains(open[open.count - 2].callee ?? "")
    else { return nil }
    return classRefusal(text)
  }
}
