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
    return PageCheck(roots: walker.roots, isDocument: self is Document).refusals
  }
}

/// What the page check walks: each element, and `Optional` and `Array` of nodes. A part is walked through its
/// `content`; `Text` holds no element; `Raw`'s markup is opaque, as is a node type of a site's own that is not a part.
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

/// Builds the tree the rules read, as each element's `walk` enters and exits it.
struct PageWalker {
  private(set) var roots: [CheckedElement] = []
  private var open: [CheckedElement] = []

  mutating func visit(_ node: any Node) {
    if let walked = node as? any WalkedNode {
      walked.walk(&self)
    } else if let part = node as? any FlowPart {
      visit(part.content)
    } else if let part = node as? any PhrasingPart {
      visit(part.content)
    }
  }

  mutating func visitAll(_ nodes: [any Node]) {
    for node in nodes {
      visit(node)
    }
  }

  mutating func enter(_ name: StaticString, _ attributes: ElementAttributes, at site: CallSite) {
    let element = CheckedElement(name: name.description, attributes: attributes, site: site)
    if let parent = open.last {
      parent.children.append(element)
    } else {
      roots.append(element)
    }
    open.append(element)
  }

  mutating func exit() {
    open.removeLast()
  }
}

/// An element as the rules read it: its name, its attributes, where it was written and its child elements.
final class CheckedElement {
  let name: String
  let attributes: ElementAttributes
  let site: CallSite
  var children: [CheckedElement] = []

  init(name: String, attributes: ElementAttributes, site: CallSite) {
    self.name = name
    self.attributes = attributes
    self.site = site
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

/// The attributes an element's render writes, read by name: a boolean attribute's value is the empty string. The ids
/// they name are kept apart, each with its attribute's name.
struct ElementAttributes: AttributeWriter {
  private(set) var values: [String: String] = [:]
  private(set) var references: [(attribute: String, id: ID)] = []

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
}

/// The rules judged over a walked tree, in document order; a template's contents are judged as a fragment of their
/// own after the element that holds them, with ids of their own.
struct PageCheck {
  private(set) var refusals: [Refusal] = []

  init(roots: [CheckedElement], isDocument: Bool) {
    check(fragment: roots, isDocument: isDocument)
  }

  private mutating func check(fragment roots: [CheckedElement], isDocument: Bool) {
    var visits: [Visit] = []
    var templates: [CheckedElement] = []
    let idCounts = Dictionary(
      (roots + roots.flatMap(\.descendants)).compactMap { $0["id"] }.map { ($0, 1) },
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
    var page = PageState()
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
      check(fragment: template.children, isDocument: false)
    }
  }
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

/// What the rules count over a fragment as they go: the ids written, the visible `main`s, the `base`s.
struct PageState {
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
