// The page check's rules (decision 33), each citing the section of the pinned page it holds; the tables it reads from
// the specifications are Check.generated.swift's. Rules marked "whole document" are judged only on a `Document`.

/// When an element of indices.html's interactive content is interactive.
enum InteractiveCondition: Sendable {
  case always
  case hrefPresent
  case controlsPresent
  case usemapOrControlsPresent
  case typeNotHidden

  func holds(for element: CheckedElement) -> Bool {
    switch self {
    case .always: true
    case .hrefPresent: element.has("href")
    case .controlsPresent: element.has("controls")
    case .usemapOrControlsPresent: element.has("usemap") || element.has("controls")
    case .typeNotHidden: element["type"] != "hidden"
    }
  }
}

/// A WAI-ARIA role's states and properties: those it supports, its own and inherited, and those it prohibits.
struct ARIARoleAttributes: Sendable {
  let supported: Set<String>
  let prohibited: Set<String>
}

/// One row of ARIA in HTML's rules table.
struct HTMLARIARule: Sendable {
  let implicitRole: String?
  let roles: AllowedRoles
  let aria: AllowedARIA
}

enum AllowedRoles: Sendable {
  case any
  case noRole
  /// These roles, the implicit one among them where the row allows it ("NOT RECOMMENDED" is allowed).
  case only(Set<String>)
  /// The row's roles hang on what the check does not model (a table's or a list's role).
  case notJudged
}

enum AllowedARIA: Sendable {
  case noAttributes
  case onlyHidden
  /// The global states and properties and those of the element's role: its explicit role, else `applicableRole`
  /// ("any aria-* attributes applicable to the textbox role") or its implicit one; `extra` beside the globals
  /// ("Global aria-* attributes and aria-disabled attribute"); with naming prohibited, no `aria-label` or
  /// `aria-labelledby` unless a role is given.
  case forRole(namingProhibited: Bool, applicableRole: String?, extra: Set<String>)
}

typealias Broken = (rule: String, fix: String)

/// Every rule on one element but the references to ids, in a fixed order.
func pageRules(_ visit: Visit, page: inout PageState, isDocument: Bool) -> [Broken] {
  var broken = descendantRules(visit)
  broken += mainRules(visit, page: &page, isDocument: isDocument)
  broken += structureRules(visit, page: &page)
  broken += ariaRules(visit)
  broken += nameRules(visit, page: page)
  // dom.html, "The id attribute": "must be unique amongst all the IDs in the element's tree".
  for id in visit.element.ids where !page.ids.insert(id).inserted {
    broken.append(
      (
        "id \"\(id)\" written twice",
        "give each element an id of its own, or build it from what makes the element unique"
      ))
  }
  return broken
}

// MARK: - Content models: what an element must not contain

/// An element's descendants a content model refuses, each refusal reported at the descendant, once per ancestor.
private struct DescendantRule: Sendable {
  let ancestors: Set<String>
  /// What the content model refuses, in the words of the refusal ("interactive content"), or nil when it accepts
  /// the descendant; the first rule of an ancestor that refuses it is the one reported.
  let refuses: @Sendable (CheckedElement) -> String?
}

private func named(_ names: Set<String>) -> @Sendable (CheckedElement) -> String? {
  { names.contains($0.name) ? "<\($0.name)>" : nil }
}

private func isInteractive(_ element: CheckedElement) -> Bool {
  interactiveContent[element.name]?.holds(for: element) ?? false
}

/// header, footer, sectioning content and heading content, which `th` and `dt` refuse.
private func headerFooterSectioningHeading(_ element: CheckedElement) -> String? {
  if ["header", "footer"].contains(element.name) { return "<\(element.name)>" }
  if sectioningContent.contains(element.name) { return "sectioning content" }
  if headingContent.contains(element.name) { return "heading content" }
  return nil
}

private let descendantRules: [DescendantRule] = [
  // text-level-semantics.html, the a element: "Transparent, but there must be no interactive content descendant, a
  // element descendant, or descendant with the tabindex attribute specified."
  DescendantRule(ancestors: ["a"], refuses: named(["a"])),
  DescendantRule(ancestors: ["a"], refuses: { isInteractive($0) ? "interactive content" : nil }),
  DescendantRule(
    ancestors: ["a"], refuses: { $0.has("tabindex") ? "an element with tabindex" : nil }),
  // form-elements.html, the button element: "Phrasing content, but there must be no interactive content descendant
  // and no descendant with the tabindex attribute specified."
  DescendantRule(
    ancestors: ["button"], refuses: { isInteractive($0) ? "interactive content" : nil }),
  DescendantRule(
    ancestors: ["button"], refuses: { $0.has("tabindex") ? "an element with tabindex" : nil }),
  // forms.html, the form element: "Flow content, but with no form element descendants."
  DescendantRule(ancestors: ["form"], refuses: named(["form"])),
  // forms.html, the label element: "no descendant label elements" (the labelable ones: labelRules).
  DescendantRule(ancestors: ["label"], refuses: named(["label"])),
  // sections.html, the header and footer elements: "Flow content, but with no header or footer element descendants."
  DescendantRule(ancestors: ["header", "footer"], refuses: named(["header", "footer"])),
  // sections.html, the address element: "no heading content descendants, no sectioning content descendants, and no
  // header, footer, or address element descendants."
  DescendantRule(
    ancestors: ["address"],
    refuses: { element in
      if ["header", "footer", "address"].contains(element.name) { return "<\(element.name)>" }
      if sectioningContent.contains(element.name) { return "sectioning content" }
      return headingContent.contains(element.name) ? "heading content" : nil
    }),
  // tables.html, the th element, and grouping-content.html, the dt element: "Flow content, but with no header,
  // footer, sectioning content, or heading content descendants."
  DescendantRule(ancestors: ["th", "dt"], refuses: headerFooterSectioningHeading),
  // tables.html, the caption element: "Flow content, but with no descendant table elements."
  DescendantRule(ancestors: ["caption"], refuses: named(["table"])),
  // text-level-semantics.html, the dfn element: "there must be no dfn element descendants"; form-elements.html, the
  // progress and meter elements: "no progress element descendants", "no meter element descendants".
  DescendantRule(ancestors: ["dfn"], refuses: named(["dfn"])),
  DescendantRule(ancestors: ["progress"], refuses: named(["progress"])),
  DescendantRule(ancestors: ["meter"], refuses: named(["meter"])),
  // media.html, the video and audio elements: "transparent, but with no media element descendants".
  DescendantRule(ancestors: ["video", "audio"], refuses: named(["video", "audio"])),
  // scripting.html, the noscript element: "there must be no noscript element descendants".
  DescendantRule(ancestors: ["noscript"], refuses: named(["noscript"])),
]

private func descendantRules(_ visit: Visit) -> [Broken] {
  var broken: [Broken] = []
  let element = visit.element
  var judged: Set<Int> = []
  for ancestor in visit.ancestors {
    for (index, rule) in descendantRules.enumerated()
    where rule.ancestors.contains(ancestor.name) && !judged.contains(index) {
      guard let what = rule.refuses(element) else { continue }
      judged.formUnion(
        descendantRules.indices.filter { descendantRules[$0].ancestors.contains(ancestor.name) })
      broken.append(
        (
          "\(what) inside <\(ancestor.name)>",
          "move the <\(element.name)> out of the <\(ancestor.name)>"
        ))
      break
    }
  }
  broken += labelRules(visit)
  return broken
}

/// forms.html, the label element: "Phrasing content, but with no descendant labelable elements unless it is the
/// element's labeled control". The labeled control is the element whose id `for` names, else the label's first
/// labelable descendant.
private func labelRules(_ visit: Visit) -> [Broken] {
  let element = visit.element
  guard isLabelable(element),
    let label = visit.ancestors.first(where: { $0.name == "label" })
  else { return [] }
  if let target = label["for"] {
    guard element["id"] != target else { return [] }
    return [
      (
        "<\(element.name)> inside a <label> for \"\(target)\"",
        "move the <\(element.name)> out of the label, or point the label's for: at it"
      )
    ]
  }
  guard label.descendants.first(where: isLabelable) !== element else {
    return []
  }
  return [
    (
      "a second labelable <\(element.name)> inside one <label>",
      "move the <\(element.name)> out of the label: a label labels one control"
    )
  ]
}

/// indices.html's labelable elements, but an input in the Hidden state: input.html lists such an input as labelable
/// only "If the type attribute is not in the Hidden state".
private func isLabelable(_ element: CheckedElement) -> Bool {
  labelableElements.contains(element.name)
    && !(element.name == "input" && element["type"] == "hidden")
}

/// grouping-content.html, the main element: "A document must not have more than one main element that does not
/// have the hidden attribute specified" (whole document), and "a hierarchically correct main element is one whose
/// ancestor elements are limited to html, body, div, form without an accessible name, and autonomous custom
/// elements".
private func mainRules(_ visit: Visit, page: inout PageState, isDocument: Bool) -> [Broken] {
  guard visit.element.name == "main" else { return [] }
  var broken: [Broken] = []
  let named = { (form: CheckedElement) in
    form.has("aria-label") || form.has("aria-labelledby") || form.has("title")
  }
  if let wrong = visit.ancestors.first(where: { ancestor in
    !["html", "body", "div"].contains(ancestor.name)
      && !(ancestor.name == "form" && !named(ancestor))
  }) {
    broken.append(
      (
        "<main> inside <\(wrong.name)>",
        "a main stands only in body, div or an unnamed form: move it out of the <\(wrong.name)>"
      ))
  }
  if isDocument && !visit.element.has("hidden") {
    page.visibleMains += 1
    if page.visibleMains == 2 {
      broken.append(("a second visible <main>", "keep one main, or give the others hidden: true"))
    }
  }
  return broken
}

// MARK: - Structure the fields' types do not hold (decisions 17 and 22)

private func structureRules(_ visit: Visit, page: inout PageState) -> [Broken] {
  let element = visit.element
  var broken: [Broken] = []
  switch element.name {
  case "img":
    // embedded-content.html, the img element: "At least one of the src and srcset attributes must be present."
    if !element.has("src") && !element.has("srcset") {
      broken.append(("<img> without src or srcset", "give it src: or srcset:"))
    }
  case "picture":
    broken += sourceRules(element)
  case "video", "audio":
    broken += defaultTrackRules(element)
  case "track":
    // media.html, the track element: srclang "must be present if the element's kind attribute is in the subtitles
    // state", which is also its missing value default.
    if (element["kind"] ?? "subtitles") == "subtitles" && !element.has("srclang") {
      broken.append(
        (
          "<track> of kind subtitles without srclang",
          "give it attributes: [Attribute(name: \"srclang\", value: \"en\")]"
        ))
    }
  case "th":
    broken += scopeRules(visit)
  case "base":
    // semantics.html, the base element: "There must be no more than one base element per document."
    page.bases += 1
    if page.bases == 2 {
      broken.append(("a second <base>", "keep one base element"))
    }
  default:
    break
  }
  return broken
}

/// embedded-content.html, the source element in a picture: "When a source element has a following sibling source
/// element or img element with a srcset attribute specified, it must have at least one of the following: a media
/// attribute ... not the empty string and not ... "all"; a type attribute". Reported at the picture, naming the
/// source by its place.
private func sourceRules(_ picture: CheckedElement) -> [Broken] {
  var broken: [Broken] = []
  let children = picture.children
  for (index, source) in children.enumerated() where source.name == "source" {
    let following = children.dropFirst(index + 1)
    guard
      following.contains(where: { $0.name == "source" || ($0.name == "img" && $0.has("srcset")) })
    else { continue }
    // "after stripping leading and trailing ASCII whitespace, is not the empty string and is not an ASCII
    // case-insensitive match for the string "all"".
    let media = Array((source["media"] ?? "").utf8).map(asciiLowercased)
    let trimmed = media.drop(while: isASCIIWhitespace).reversed().drop(while: isASCIIWhitespace)
    guard (trimmed.isEmpty || Array(trimmed.reversed()) == Array("all".utf8)) && !source.has("type")
    else { continue }
    broken.append(
      (
        "<source> \(index + 1) is followed by another source but has no media or type, so the ones after it are never chosen",
        "give it type:, or attributes: [Attribute(name: \"media\", value: …)]"
      ))
  }
  return broken
}

/// media.html, the track element: "Each media element must have no more than one track element child whose kind
/// attribute is in the subtitles or captions state and whose default attribute is specified", and the same for the
/// descriptions and the chapters metadata states.
private func defaultTrackRules(_ media: CheckedElement) -> [Broken] {
  var seen: Set<String> = []
  var broken: [Broken] = []
  for track in media.children where track.name == "track" && track.has("default") {
    let kind = track["kind"] ?? "subtitles"
    let group = kind == "captions" ? "subtitles" : kind
    guard ["subtitles", "descriptions", "chapters"].contains(group) else { continue }
    if !seen.insert(group).inserted {
      let kinds = group == "subtitles" ? "subtitles or captions" : group
      broken.append(
        (
          "a second default <track> of kind \(kinds) in one <\(media.name)>",
          "mark one of them default"
        ))
    }
  }
  return broken
}

/// tables.html, the th element: "A th element's scope attribute must not be in the Row Group state if the element is
/// not anchored in a row group, nor in the Column Group state if the element is not anchored in a column group." A
/// cell's column is where tables.html's forming of a table places it in its row group (`column(of:)`).
private func scopeRules(_ visit: Visit) -> [Broken] {
  let cell = visit.element
  switch cell["scope"] {
  case "rowgroup":
    let group = visit.ancestors.dropFirst().first
    guard let group, ["thead", "tbody", "tfoot"].contains(group.name) else {
      return [
        (
          "<th scope=rowgroup> outside a row group",
          "put its row in a Tbody, Thead or Tfoot, or give it scope: .row"
        )
      ]
    }
    return []
  case "colgroup":
    guard visit.ancestors.count > 1,
      let table = visit.ancestors.first(where: { $0.name == "table" })
    else { return [] }
    let column = column(of: cell, inRowsOf: visit.ancestors[1])
    let grouped = table.children.filter { $0.name == "colgroup" }.reduce(0) { total, group in
      total + max(1, group.children.reduce(0) { $0 + span($1["span"]) })
    }
    guard column >= grouped else { return [] }
    return [
      (
        "<th scope=colgroup> outside a column group",
        "give the table a Colgroup over its column, or give it scope: .col"
      )
    ]
  default:
    return []
  }
}

private func span(_ value: String?) -> Int {
  value.flatMap { Int($0) } ?? 1
}

/// The column `cell` is anchored in, by tables.html's algorithm for processing rows over the rows of `group` (a row
/// group, or the table for rows directly in it): a cell takes the first column no cell above still spans down into.
/// A rowspan of 0 spans to the group's end; colspan is clamped to 1,000 and rowspan to 65,534, as the algorithm does.
private func column(of cell: CheckedElement, inRowsOf group: CheckedElement) -> Int {
  var rowsLeft: [Int] = []
  for row in group.children where row.name == "tr" {
    var x = 0
    for current in row.children where current.name == "td" || current.name == "th" {
      while x < rowsLeft.count && rowsLeft[x] > 0 { x += 1 }
      if current === cell { return x }
      let columns = min(max(span(current["colspan"]), 1), 1_000)
      let rowspan = current["rowspan"].flatMap { Int($0) } ?? 1
      let rows = rowspan == 0 ? Int.max : min(max(rowspan, 1), 65_534)
      if rowsLeft.count < x + columns {
        rowsLeft += Array(repeating: 0, count: x + columns - rowsLeft.count)
      }
      for column in x..<(x + columns) {
        rowsLeft[column] = rows
      }
      x += columns
    }
    rowsLeft = rowsLeft.map { $0 == Int.max ? $0 : max(0, $0 - 1) }
  }
  return 0
}

// MARK: - ARIA

/// The ARIA in HTML row an element follows: `a` and `area` by their href, `img` by its name, `input` by its type and
/// list, `select` by multiple and size; nil for an element the table has no row for (SVG's shapes).
private func htmlARIARow(_ element: CheckedElement) -> HTMLARIARule? {
  let id: String
  switch element.name {
  case "a", "area":
    id = "el-" + element.name + (element.has("href") ? "" : "-no-href")
  case "h1", "h2", "h3", "h4", "h5", "h6":
    id = "el-h1-h6"
  case "img":
    // "If the img has an empty alt (alt="") and lacks any other img naming methods".
    let named =
      element["alt"] != "" || element.has("aria-label") || element.has("aria-labelledby")
      || element.has("title")
    id = named ? "el-img" : "el-img-no-name"
  case "input":
    let type = element["type"] ?? "text"
    let listed = ["text", "search", "tel", "url", "email"].contains(type) && element.has("list")
    id = listed ? "el-input-text-list" : "el-input-" + type
  case "select":
    let size = element["size"].flatMap { Int($0) } ?? 1
    id = element.has("multiple") || size > 1 ? "el-select-multiple-or-size-greater-1" : "el-select"
  default:
    id = "el-" + element.name
  }
  return htmlARIARows[id]
}

/// html-aria.html's rules table (the roles and `aria-*` an element allows) and WAI-ARIA 1.2's role characteristics
/// (the states and properties a role supports and prohibits); and html-aria.html's "Authors MAY use the aria-hidden
/// attribute on any HTML element that allows Global aria-* attributes to be specified, with the exception of focusable
/// elements and the body element."
private func ariaRules(_ visit: Visit) -> [Broken] {
  let element = visit.element
  let tag = "<\(element.name)>"
  let aria = element.attributes.values.keys.filter { $0.hasPrefix("aria-") }.sorted()
  var broken: [Broken] = []
  if element["aria-hidden"] == "true" && (element.name == "body" || isFocusable(visit)) {
    broken.append(
      (
        "aria-hidden=\"true\" on \(element.name == "body" ? tag : "a focusable \(tag)")",
        element.name == "body"
          ? "drop it: the whole page would be hidden"
          : "drop it, or take the element out of the focus order"
      ))
  }
  guard let row = htmlARIARow(element) else { return broken }
  let role = element["role"]
  if let role {
    switch row.roles {
    case .noRole:
      broken.append(("role=\(role) on \(tag)", "ARIA in HTML allows \(tag) no role: drop role:"))
    case .only(let allowed)
    where !allowed.contains(role) && !(role == "presentation" && allowed.contains("none")):
      broken.append(
        (
          "role=\(role) on \(tag)",
          "ARIA in HTML allows \(tag) only \(allowed.sorted().joined(separator: ", ")): use one, or another element"
        ))
    default:
      break
    }
  }
  switch row.aria {
  case .noAttributes:
    for name in aria {
      broken.append(
        ("\(name) on \(tag)", "ARIA in HTML allows \(tag) no aria-* attribute: drop it"))
    }
  case .onlyHidden:
    for name in aria where name != "aria-hidden" {
      broken.append(("\(name) on \(tag)", "ARIA in HTML allows \(tag) only aria-hidden: drop it"))
    }
  case .forRole(let namingProhibited, let applicableRole, let extra):
    let judged = role ?? applicableRole ?? row.implicitRole
    let table = judged.flatMap { ariaRoleAttributes[$0 == "none" ? "presentation" : $0] }
    for name in aria where !extra.contains(name) {
      if let judged, let table {
        if table.prohibited.contains(name) {
          broken.append(
            (
              "\(name) on \(tag) of role \(judged)",
              "WAI-ARIA prohibits it on role \(judged): drop it, or give the element a role that takes it"
            ))
        } else if !table.supported.contains(name) {
          broken.append(
            (
              "\(name) on \(tag) of role \(judged)",
              "role \(judged) does not support it: drop it, or give the element a role that does"
            ))
        }
      } else if !ariaGlobalAttributes.contains(name) {
        broken.append(
          (
            "\(name) on \(tag), which has no role",
            "only global aria-* attributes stand here: drop it, or give the element a role that takes it"
          ))
      }
      if role == nil && namingProhibited && (name == "aria-label" || name == "aria-labelledby")
        && !(table?.prohibited.contains(name) ?? false)
      {
        broken.append(
          (
            "\(name) on \(tag)",
            "ARIA in HTML prohibits naming \(tag): put the text in its content, or use an element that is named"
          ))
      }
    }
  }
  return broken
}

/// html-aria.html: "A focusable element is any element which can be focused by use of keyboard or pointer device":
/// interactive content but `label`, `details` (whose `summary` takes the focus) and `img` (a usemap's areas take it),
/// `summary`, an element with
/// tabindex or editable (contenteditable but "false"); not one rendered nowhere or inert (in or under `hidden` or
/// `inert`, interaction.html), nor a disabled control (its own `disabled`, or a disabled fieldset's outside the
/// fieldset's first legend, form-control-infrastructure.html).
private func isFocusable(_ visit: Visit) -> Bool {
  let element = visit.element
  if ([element] + visit.ancestors).contains(where: { $0.has("hidden") || $0.has("inert") }) {
    return false
  }
  if element.has("tabindex")
    || (element.has("contenteditable") && element["contenteditable"] != "false")
  {
    return true
  }
  if isDisabled(visit) { return false }
  if element.name == "summary" { return true }
  return isInteractive(element) && !["label", "details", "img"].contains(element.name)
}

/// form-control-infrastructure.html: a control is disabled when it has `disabled`, or "is a descendant of a fieldset
/// element whose disabled attribute is specified, and is not a descendant of that fieldset element's first legend
/// element child".
private func isDisabled(_ visit: Visit) -> Bool {
  let element = visit.element
  guard ["button", "input", "select", "textarea"].contains(element.name) else { return false }
  if element.has("disabled") { return true }
  var below = element
  for ancestor in visit.ancestors {
    if ancestor.name == "fieldset" && ancestor.has("disabled")
      && ancestor.children.first(where: { $0.name == "legend" }) !== below
    {
      return true
    }
    below = ancestor
  }
  return false
}

// MARK: - Accessible names (decision 42)

/// wai-aria-1.2.html: the link and button roles' "Accessible Name Required: True"; html-aam-1.0.html computes an
/// `a`'s name from its aria-label or aria-labelledby, its subtree, then its title, and a `button`'s from those and
/// its associated labels: "If none of the above yield a usable text string there is no accessible name". Judged on an
/// `a` with `href` and a `button` rendered when the page loads, as a script may write the words of one that is not
/// before it is shown; what the walk cannot read passes (decision 36).
private func nameRules(_ visit: Visit, page: borrowing PageState) -> [Broken] {
  let element = visit.element
  let isLink = element.name == "a" && element.has("href")
  guard page.judgesNames, isLink || element.name == "button", isRenderedAtLoad(visit) else {
    return []
  }
  if element.has("aria-label") || element.has("aria-labelledby") || element.has("title")
    || namesFromContent(element)
  {
    return []
  }
  if element.name == "button"
    && (visit.ancestors.contains { $0.name == "label" }
      || element["id"].map(page.labelledIDs.contains) == true)
  {
    return []
  }
  return [
    (
      "<\(isLink ? "a href" : "button")> with no accessible name",
      "give it text, an Img of alt text, an SVG with an SVGTitle, or aria: ARIA(label: …)"
    )
  ]
}

/// accname-1.2.html's Name From Content: the element's text, or a child that gives some.
private func namesFromContent(_ element: CheckedElement) -> Bool {
  element.content.text || element.content.opaque || element.children.contains(where: givesName)
}

/// Whether a descendant adds to its ancestor's name, by accname-1.2.html's steps: none when hidden ("Hidden Not
/// Referenced"; a template's contents are not rendered), its aria-label or aria-labelledby (the text an id names is
/// not computed: a missed refusal at worst), an `img`'s alt (alt="" is presentational), its content, its title
/// ("Tooltip"). A `Raw` may hold text the walk cannot read, so it does.
private func givesName(_ node: CheckedElement) -> Bool {
  if node.name == CheckedElement.raw { return true }
  if node.name == "template" || node.has("hidden") || node["aria-hidden"] == "true" {
    return false
  }
  if node.has("aria-label") || node.has("aria-labelledby") || node.has("title") { return true }
  if node.name == "img" { return (node["alt"] ?? "") != "" }
  return namesFromContent(node)
}

/// Whether the element is rendered and exposed when the page loads: not in or under `hidden`, `inert`,
/// `aria-hidden="true"` or a `popover` (interaction.html, popover.html: hidden until shown), nor in a `dialog`
/// without `open`, nor in a `details` without `open` outside its `summary` (interactive-elements.html).
private func isRenderedAtLoad(_ visit: Visit) -> Bool {
  let path = [visit.element] + visit.ancestors
  if path.contains(where: {
    $0.has("hidden") || $0.has("inert") || $0.has("popover") || $0["aria-hidden"] == "true"
  }) {
    return false
  }
  for index in path.indices.dropFirst() where !path[index].has("open") {
    switch path[index].name {
    case "dialog": return false
    case "details" where path[index - 1].name != "summary": return false
    default: continue
    }
  }
  return true
}

// MARK: - References to ids (whole document)

/// dom.html: an attribute that names an element by its id (`for`, `form`, `list`, `headers`, `popovertarget`, the ARIA
/// references), htmx's `#id` selectors, SVG's `url(#id)` and an `href` of `#id` name an id an element of the document
/// has. browsing-the-web.html's indicated part takes an href's fragment as written, then percent-decoded; `#` and a
/// fragment that decodes to `top` in any ASCII case are the top of the document.
func referenceRule(_ visit: Visit, ids: Set<String>) -> [Broken] {
  var broken: [Broken] = []
  for reference in visit.element.attributes.references where !ids.contains(reference.id.value) {
    broken.append(
      (
        "\(reference.attribute) names id \"\(reference.id.value)\", which no element has",
        "give the element it means that id, or drop the reference"
      ))
  }
  if let href = visit.element["href"], href.hasPrefix("#") {
    let fragment = String(href.dropFirst())
    let decoded = percentDecoded(fragment)
    guard
      !fragment.isEmpty && !ids.contains(fragment) && !ids.contains(decoded)
        && String(decoding: decoded.utf8.map(asciiLowercased), as: UTF8.self) != "top"
    else { return broken }
    broken.append(
      (
        "href \"\(href)\" names an id no element has",
        "give the element it means id \"\(decoded)\", or link elsewhere"
      ))
  }
  return broken
}

/// `text` with each `%` and two hex digits decoded as a byte, the bytes read as UTF-8 (url.html's percent-decode).
private func percentDecoded(_ text: String) -> String {
  let bytes = Array(text.utf8)
  var out: [UInt8] = []
  var index = 0
  while index < bytes.count {
    if bytes[index] == UInt8(ascii: "%"), index + 2 < bytes.count,
      let byte = UInt8(String(decoding: bytes[(index + 1)...(index + 2)], as: UTF8.self), radix: 16)
    {
      out.append(byte)
      index += 3
    } else {
      out.append(bytes[index])
      index += 1
    }
  }
  return String(decoding: out, as: UTF8.self)
}
