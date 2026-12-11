// What TypedHTML and typedhtml-lint share, below both (DESIGN.md decision 13): the rules on an attribute's name and
// on an id's and a class's words, with their refusal texts, which TypedHTML traps with at the first render and the
// lint refuses a literal with at the build (decisions 28 and 40), so both say the same words; the names `Hx` writes;
// and infra's ASCII bytes, which those rules and the library read.

/// Not empty and without ASCII whitespace, which `ID` and `Class` require.
private func isOneToken(_ text: String) -> Bool {
  !text.isEmpty && !text.utf8.contains(where: isASCIIWhitespace)
}

/// `ID`'s refusal of its value, nil when it takes it.
package func idRefusal(_ value: String) -> String? {
  isOneToken(value)
    ? nil
    : "ID \"\(value)\": an id is one token, not empty and without whitespace; write it as one word such as \"email-field\""
}

/// `Class`'s refusal of its name, nil when it takes it.
package func classRefusal(_ name: String) -> String? {
  isOneToken(name)
    ? nil
    : "Class \"\(name)\": a Class is one class name; write each as its own value, as in [\"card\", \"wide\"]"
}

/// `Attribute.init`'s refusal: a name the HTML syntax refuses, then one with an ASCII capital, SVG's (`pathLength`)
/// included, as parsing.html's "adjust SVG attributes" gives them back and lowercase is the one spelling.
package func attributeNameRefusal(_ name: String) -> String? {
  if name.isEmpty
    || name.utf8.contains(where: { $0 <= 0x20 || $0 == 0x7F || forbiddenInName.contains($0) })
  {
    return
      "Attribute name \"\(name)\": a name holds no space, quote, \">\", \"/\" or \"=\"; write it as the parser reads it"
  }
  if name.utf8.contains(where: isASCIIUpper) {
    return
      "Attribute name \"\(name)\": the HTML parser lowers a name (and gives SVG's its capitals back): write it as \"\(name.lowercased())\""
  }
  return nil
}

/// `DataAttribute.init`'s refusal: a name outside dom.html's custom data attribute names after `data-`, restricted to
/// ASCII.
package func dataAttributeNameRefusal(_ name: String) -> String? {
  let taken =
    !name.isEmpty && !name.hasPrefix("data-")
    && name.utf8.allSatisfy {
      isASCIILower($0) || isASCIIDigit($0) || $0 == 0x2D || $0 == 0x5F || $0 == 0x2E
    }
  return taken
    ? nil
    : "DataAttribute name \"\(name)\": give the part after data-, in lowercase ASCII letters, digits, \"-\", \"_\" or \".\""
}

/// What `element`'s `attributes:` refuses of `name`, in its trap's order; a name given twice is the trap's alone, as
/// only it sees the list. `element` is a type name; with none, or one with no row (a site's own part), only what every
/// element refuses, said of "an element's attributes" and decided "for every element".
package func attributeRefusal(_ name: String, element: String?) -> String? {
  let read = element.flatMap { element in
    typedAttributes[element].map { (element: element, row: $0) }
  }
  let who = read.map { "\($0.element)'s attributes" } ?? "an element's attributes"
  if let read {
    if let svgName = read.row.own.keys.first(where: { $0 != name && $0.lowercased() == name }) {
      return
        "\(who) give \(name), which the HTML parser reads as SVG's \(svgName): pass it as \(svgName):"
    }
    if let fix = read.row.own[name] ?? read.row.globals[name] {
      return "\(who) give \(name), which TypedHTML decides for \(read.element): \(fix)"
    }
  } else if let fix = typedByEveryElement[name] {
    return "\(who) give \(name), which TypedHTML decides for every element: \(fix)"
  }
  if name.hasPrefix("aria-") || name == "role" {
    return read?.row.ariaRefusal.map { "\(who) give \(name), but \($0)" }
      ?? "\(who) give \(name): pass it as role: or aria: ARIA(…)"
  }
  let takesHx = takesHx(read?.row)
  if hxAttributeNames.contains(name) {
    guard let read, !takesHx else { return "\(who) give \(name): pass it as hx: Hx(…)" }
    return "\(who) give \(name), but \(read.element) takes no htmx attributes"
  }
  if name.hasPrefix("data-") {
    return "\(who) give \(name): pass it as dataset: [DataAttribute(name:value:)]"
  }
  // Hx takes no hx-on*: inline script, as an on* handler is.
  if name.hasPrefix("hx-on") {
    return "\(who) give \(name), an event handler, which runs inline script: use a Script file"
  }
  if name.hasPrefix("on") && name.utf8.dropFirst(2).allSatisfy(isASCIILower) {
    return "\(who) give \(name), an event handler, which runs inline script: "
      + (takesHx ? "use htmx (hx:) or a Script file" : "use a Script file")
  }
  return nil
}

/// What `element`'s `dataset:` refuses of `name`, the part after `data-`: what htmx reads as one of its attributes.
/// A name given twice is the trap's alone.
package func datasetRefusal(_ name: String, element: String) -> String? {
  let read = "\(element)'s dataset gives data-\(name), which htmx reads as \(name)"
  if name.hasPrefix("hx-on") {
    return "\(read), an event handler, which runs inline script: use a Script file"
  }
  guard hxAttributeNames.contains(name) else { return nil }
  return takesHx(typedAttributes[element])
    ? "\(read): pass it as hx: Hx(…)" : "\(read), but \(element) takes no htmx attributes"
}

/// An element not read is taken to take `hx:`, as most do.
private func takesHx(_ row: TypedAttributes?) -> Bool {
  row?.takesHx ?? true
}

/// What one element's `attributes:` refuses as typed: its own names, SVG's in their case, and the globals it takes,
/// each with the fix its refusal names. `ariaRefusal`: nil when it takes `aria:`, else why it takes no role or aria-*;
/// `takesHx`: whether it takes `hx:`, so no fix names a parameter the element lacks.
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

/// The attributes `Hx` writes (decision 27): its render writes each `name`, and `attributes:` and `dataset:` refuse
/// them.
package enum HxAttribute: CaseIterable, Sendable {
  case get, post, put, patch, delete, target, swap, trigger, select, vals, confirm, indicator
  case pushURL, boost, disabledElt, include, params, headers, sync

  package var name: StaticString {
    switch self {
    case .get: "hx-get"
    case .post: "hx-post"
    case .put: "hx-put"
    case .patch: "hx-patch"
    case .delete: "hx-delete"
    case .target: "hx-target"
    case .swap: "hx-swap"
    case .trigger: "hx-trigger"
    case .select: "hx-select"
    case .vals: "hx-vals"
    case .confirm: "hx-confirm"
    case .indicator: "hx-indicator"
    case .pushURL: "hx-push-url"
    case .boost: "hx-boost"
    case .disabledElt: "hx-disabled-elt"
    case .include: "hx-include"
    case .params: "hx-params"
    case .headers: "hx-headers"
    case .sync: "hx-sync"
    }
  }
}

package let hxAttributeNames: Set<String> = Set(HxAttribute.allCases.map { $0.name.description })

/// The syntax refuses all but `<`, which no name needs.
private let forbiddenInName: Set<UInt8> = [0x22, 0x27, 0x3E, 0x2F, 0x3D, 0x3C]

/// infra's ASCII whitespace.
package func isASCIIWhitespace(_ byte: UInt8) -> Bool {
  byte == 0x20 || byte == 0x09 || byte == 0x0A || byte == 0x0C || byte == 0x0D
}

func isASCIIUpper(_ byte: UInt8) -> Bool {
  byte >= 0x41 && byte <= 0x5A
}

func isASCIILower(_ byte: UInt8) -> Bool {
  byte >= 0x61 && byte <= 0x7A
}

package func isASCIILetter(_ byte: UInt8) -> Bool {
  isASCIIUpper(byte) || isASCIILower(byte)
}

func isASCIIDigit(_ byte: UInt8) -> Bool {
  byte >= 0x30 && byte <= 0x39
}

package func isASCIIAlphanumeric(_ byte: UInt8) -> Bool {
  isASCIILetter(byte) || isASCIIDigit(byte)
}

package func asciiLowercased(_ byte: UInt8) -> UInt8 {
  isASCIIUpper(byte) ? byte + 0x20 : byte
}
