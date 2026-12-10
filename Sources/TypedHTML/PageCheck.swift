public struct Refusal: Equatable, Sendable, CustomStringConvertible {
  public let fileID: String
  public let line: UInt
  /// Element names from the fragment's root, with `#id` or `:nth-of-type(n)` where a name alone would not say which.
  public let path: String
  public let rule: String
  public let fix: String

  public var description: String {
    "\(fileID):\(line): \(path): \(rule): \(fix)"
  }
}

extension Node {
  /// Decision 33. Off a `Document`, a reference to an id is not judged: its target may stand outside the fragment.
  public func check() -> [Refusal] {
    var walker = PageWalker()
    walker.visit(self)
    return checkFragment(walker.finish(), isDocument: self is Document)
  }
}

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

/// Noncopyable, so what it gathers has one owner (decision 35).
struct PageWalker: ~Copyable {
  private var roots: [CheckedElement] = []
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

  /// ASCII whitespace alone is no text: accname 1.2 trims a name.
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

  consuming func finish() -> [CheckedElement] {
    roots
  }
}

final class CheckedElement {
  /// Capitalized, so no HTML element's name.
  static let raw = "Raw"

  let name: String
  let attributes: CheckedAttributes
  let site: CallSite
  let children: [CheckedElement]
  let content: CheckedContent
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

  var ids: [String] {
    rawIDs + (self["id"].map { [$0] } ?? [])
  }

  subscript(attribute: String) -> String? {
    attributes.values[attribute]
  }

  func has(_ attribute: String) -> Bool {
    attributes.values[attribute] != nil
  }

  /// Not a template's contents: they are a fragment of their own.
  var descendants: [CheckedElement] {
    children.flatMap { child in
      child.name == "template" ? [child] : [child] + child.descendants
    }
  }
}

struct CheckedContent {
  let text: Bool
  let opaque: Bool
}

struct CheckedAttributes {
  let values: [String: String]
  let references: [(attribute: String, id: ID)]
}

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
      visits.append(Visit(element: element, ancestorsNearestFirst: ancestors, path: elementPath))
      if element.name == "template" {
        templates.append(element)
      } else {
        collect(element.children, ancestors: [element] + ancestors, path: elementPath)
      }
    }
  }
  // A document's path starts at head or body: every path would start with html.
  if isDocument, let html = roots.first {
    visits.append(Visit(element: html, ancestorsNearestFirst: [], path: "html"))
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

struct Visit {
  let element: CheckedElement
  let ancestorsNearestFirst: [CheckedElement]
  let path: String
}

/// Names are not judged in a template's contents, which a script fills before they are shown. Noncopyable, so what
/// it counts has one owner (decision 35).
struct PageState: ~Copyable {
  let labelledIDs: Set<String>
  let judgesNames: Bool
  var ids: Set<String> = []
  var visibleMains = 0
  var bases = 0
}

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
