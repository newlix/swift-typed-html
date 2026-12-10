// The page check (decision 33): `check()` walks the typed tree, not the rendered string, into a tree of each
// element's name and the attributes its render writes, and judges that tree by the rules of PageRules.swift.

/// A rule of the specifications a page breaks, where, and how to mend it: `description` is the whole line, starting
/// with the line that wrote the element (decision 32), `Pages/Jobs.swift:42: body > main > form > button > a:
/// interactive content inside <button>: move the <a> out of the <button>`.
public struct Refusal: Equatable, Sendable, CustomStringConvertible {
  /// The file that wrote the element, as `#fileID` gives it.
  public let fileID: String
  /// The line that wrote the element.
  public let line: UInt
  /// The element's path from the fragment's root: element names, with `#id` or `:nth-of-type(n)` where a name alone
  /// would not say which one.
  public let path: String
  /// The rule broken.
  public let rule: String
  /// What mends it.
  public let fix: String

  public var description: String {
    "\(fileID):\(line): \(path): \(rule): \(fix)"
  }
}

extension Node {
  /// The refusals of the page check (decision 33), in document order. On a `Document` every rule is judged; on any
  /// other node, a fragment of a page, a reference to an id is not, as its target may stand outside the fragment.
  public func check() -> [Refusal] {
    var walker = PageWalker()
    walker.visit(self)
    return checkFragment(walker.finish(), isDocument: self is Document)
  }
}

/// What the page check walks: each element, and `Optional` and `Array` of nodes. A part is walked through its
/// `content`; a `String` or `Words` is text, which the element holding it records; `Raw`'s markup is opaque but for
/// the ids it writes (decision 36), and a node type of a site's own that is not a part is opaque, which the element
/// holding it records too.
protocol WalkedNode {
  func walk(_ walker: inout PageWalker)
}

extension Optional: WalkedNode where Wrapped: Node {
  func walk(_ walker: inout PageWalker) {
    if case .some(let node) = self {
      walker.visit(node)
    }
  }
}

extension Array: WalkedNode where Element: Node {
  func walk(_ walker: inout PageWalker) {
    for node in self {
      walker.visit(node)
    }
  }
}

/// Builds the tree the rules read, as each element's `walk` enters and exits it. Noncopyable, as `HTMLWriter` is, so
/// what it gathers has one owner (decision 35).
struct PageWalker: ~Copyable {
  private var roots: [CheckedElement] = []
  /// The elements entered and not yet exited, outermost first, beside the children each has so far and what it
  /// holds besides elements.
  private var open: [(name: String, attributes: CheckedAttributes, site: CallSite)] = []
  private var openChildren: [[CheckedElement]] = []
  private var openContent: [(text: Bool, opaque: Bool)] = []

  mutating func visit(_ node: any Node) {
    if let walked = node as? any WalkedNode {
      walked.walk(&self)
    } else if let part = node as? any FlowPart {
      for child in part.content {
        visit(child)
      }
    } else if let part = node as? any PhrasingPart {
      for child in part.content {
        visit(child)
      }
    } else if let text = node as? String {
      self.text(text)
    } else if let words = node as? Words {
      text(words.text)
    } else if !openContent.isEmpty {
      openContent[openContent.count - 1].opaque = true
    }
  }

  /// Text the innermost open element holds; ASCII whitespace alone is none (accname 1.2 trims a name).
  mutating func text(_ value: String) {
    guard !openContent.isEmpty, value.utf8.contains(where: { !isASCIIWhitespace($0) }) else {
      return
    }
    openContent[openContent.count - 1].text = true
  }

  mutating func visitAll(_ nodes: [any Node]) {
    for node in nodes {
      visit(node)
    }
  }

  mutating func enter(
    _ name: StaticString, _ attributes: consuming ElementAttributes, at site: CallSite
  ) {
    open.append((name.description, attributes.finish(), site))
    openChildren.append([])
    openContent.append((text: false, opaque: false))
  }

  mutating func exit() {
    let entered = open.removeLast()
    let content = openContent.removeLast()
    let element = CheckedElement(
      name: entered.name, attributes: entered.attributes, site: entered.site,
      children: openChildren.removeLast(),
      content: CheckedContent(text: content.text, opaque: content.opaque))
    if openChildren.isEmpty {
      roots.append(element)
    } else {
      openChildren[openChildren.count - 1].append(element)
    }
  }

  /// A `Raw`, entered as an element named `Raw` that writes `ids` and holds nothing the rules read.
  mutating func raw(ids: [String], at site: CallSite) {
    let element = CheckedElement(
      name: CheckedElement.raw, attributes: CheckedAttributes(values: [:], references: []),
      site: site,
      children: [], rawIDs: ids)
    if openChildren.isEmpty {
      roots.append(element)
    } else {
      openChildren[openChildren.count - 1].append(element)
    }
  }

  /// The elements walked, outermost first.
  consuming func finish() -> [CheckedElement] {
    roots
  }
}

/// An element as the rules read it: its name, its attributes, where it was written and its child elements.
final class CheckedElement {
  /// The name a `Raw` is entered under: no HTML element's, which are lowercase.
  static let raw = "Raw"

  let name: String
  let attributes: CheckedAttributes
  let site: CallSite
  let children: [CheckedElement]
  let content: CheckedContent
  /// The ids a `Raw`'s markup writes.
  let rawIDs: [String]

  init(
    name: String, attributes: CheckedAttributes, site: CallSite, children: [CheckedElement],
    content: CheckedContent = CheckedContent(text: false, opaque: false), rawIDs: [String] = []
  ) {
    self.name = name
    self.attributes = attributes
    self.site = site
    self.children = children
    self.content = content
    self.rawIDs = rawIDs
  }

  /// The ids it writes: its `id`, or a `Raw`'s.
  var ids: [String] {
    rawIDs + (self["id"].map { [$0] } ?? [])
  }

  subscript(attribute: String) -> String? {
    attributes.values[attribute]
  }

  func has(_ attribute: String) -> Bool {
    attributes.values[attribute] != nil
  }

  /// Every element inside this one, in document order, but a template's contents (a fragment of their own).
  var descendants: [CheckedElement] {
    children.flatMap { child in
      child.name == "template" ? [child] : [child] + child.descendants
    }
  }
}

/// What an element holds besides its child elements, as the accessible name rule reads it (decision 42): text that
/// is not ASCII whitespace alone, and a node the walk cannot read.
struct CheckedContent {
  let text: Bool
  let opaque: Bool
}

/// The attributes an element's render writes, by name (a boolean attribute's value is the empty string), and apart,
/// each id they name with its attribute's name.
struct CheckedAttributes {
  let values: [String: String]
  let references: [(attribute: String, id: ID)]
}

/// Reads the attributes an element's render writes into `CheckedAttributes`: an `AttributeWriter`, so the check judges
/// what a render writes, and noncopyable, as `HTMLWriter` is (decision 35).
struct ElementAttributes: AttributeWriter, ~Copyable {
  private var values: [String: String] = [:]
  private var references: [(attribute: String, id: ID)] = []

  mutating func attribute(_ name: StaticString, _ value: String?) {
    if let value { values[name.description] = value }
  }

  mutating func boolean(_ name: StaticString, _ value: Bool) {
    if value { values[name.description] = "" }
  }

  mutating func reference(_ name: StaticString, _ value: ID?) {
    attribute(name, value?.value)
    namedIDs(name, value.map { [$0] } ?? [])
  }

  mutating func references(_ name: StaticString, _ values: [ID]) {
    tokens(name, values.map(\.value))
    namedIDs(name, values)
  }

  mutating func dataAttribute(_ name: StaticString, _ value: String) {
    values["data-\(name)"] = value
  }

  mutating func namedIDs(_ name: StaticString, _ ids: [ID]) {
    references += ids.map { (attribute: name.description, id: $0) }
  }

  consuming func finish() -> CheckedAttributes {
    CheckedAttributes(values: values, references: references)
  }
}

/// The rules judged over a walked tree, in document order; a template's contents are judged as a fragment of their
/// own after the element that holds them, with ids of their own.
private func checkFragment(
  _ roots: [CheckedElement], isDocument: Bool, isTemplate: Bool = false
) -> [Refusal] {
  var visits: [Visit] = []
  var templates: [CheckedElement] = []
  let idCounts = Dictionary(
    (roots + roots.flatMap(\.descendants)).flatMap(\.ids).map { ($0, 1) },
    uniquingKeysWith: +)
  func collect(_ siblings: [CheckedElement], ancestors: [CheckedElement], path: String) {
    for element in siblings {
      let segment = pathSegment(element, siblings: siblings, idCounts: idCounts)
      let elementPath = path.isEmpty ? segment : path + " > " + segment
      visits.append(Visit(element: element, ancestors: ancestors, path: elementPath))
      if element.name == "template" {
        templates.append(element)
      } else {
        collect(element.children, ancestors: [element] + ancestors, path: elementPath)
      }
    }
  }
  // A document's path starts at head or body: every path would start with html.
  if isDocument, let html = roots.first {
    visits.append(Visit(element: html, ancestors: [], path: "html"))
    collect(html.children, ancestors: [html], path: "")
  } else {
    collect(roots, ancestors: [], path: "")
  }
  var refusals: [Refusal] = []
  // forms.html, the label element: its for "must be the ID of a labelable element", which it labels.
  let labelledIDs = Set(visits.compactMap { $0.element.name == "label" ? $0.element["for"] : nil })
  var page = PageState(labelledIDs: labelledIDs, judgesNames: !isTemplate)
  for visit in visits {
    refusals += pageRules(visit, page: &page, isDocument: isDocument).map {
      Refusal(visit, $0)
    }
  }
  if isDocument {
    let ids = Set(idCounts.keys)
    for visit in visits {
      refusals += referenceRule(visit, ids: ids).map {
        Refusal(visit, $0)
      }
    }
  }
  for template in templates {
    refusals += checkFragment(template.children, isDocument: false, isTemplate: true)
  }
  return refusals
}

extension Refusal {
  init(_ visit: Visit, _ broken: Broken) {
    self.init(
      fileID: visit.element.site.fileID.description, line: visit.element.site.line,
      path: visit.path,
      rule: broken.rule, fix: broken.fix)
  }
}

/// An element with its ancestors, nearest first, and its path.
struct Visit {
  let element: CheckedElement
  let ancestors: [CheckedElement]
  let path: String
}

/// What the rules count over a fragment as they go: the ids written, the visible `main`s, the `base`s; and what they
/// read of the whole fragment: the ids a `label` names, and whether names are judged (not in a template's contents,
/// which a script fills before they are shown). Noncopyable, as what it counts has one owner (decision 35).
struct PageState: ~Copyable {
  let labelledIDs: Set<String>
  let judgesNames: Bool
  var ids: Set<String> = []
  var visibleMains = 0
  var bases = 0
}

/// The element's name, with its id when no other element has it, else `:nth-of-type(n)` when a sibling has its
/// name.
private func pathSegment(
  _ element: CheckedElement, siblings: [CheckedElement], idCounts: [String: Int]
) -> String {
  if let id = element["id"], idCounts[id] == 1 {
    return element.name + "#" + id
  }
  let same = siblings.filter { $0.name == element.name }
  guard same.count > 1, let index = same.firstIndex(where: { $0 === element }) else {
    return element.name
  }
  return element.name + ":nth-of-type(\(index + 1))"
}
