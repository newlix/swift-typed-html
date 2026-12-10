// The subset of SVG sites draw and icon sets use (decision 30), written by hand as no pinned index lists SVG's
// elements: `SVG` stands in HTML as phrasing content and takes `SVGContent`, which stands nowhere else. Numbers are
// `Double`, written without a trailing `.0`; path data and point lists are `String`, grammars of their own.

/// What an `SVG`, a `G` or a `Defs` takes: an SVG element other than `svg`.
public protocol SVGContent: Node {}

/// A paint (`fill`, `stroke`): none, the `color` property's value, a color, or a paint server by its id (`url(#id)`).
/// `none` is `noPaint` (decision 26).
public enum Paint: Hashable, Sendable {
  case noPaint
  case currentColor
  /// A CSS color: `"#0a84ff"`, `"rgb(0 0 0 / 50%)"`.
  case color(String)
  /// A gradient or pattern in `Defs`, by its id.
  case url(ID)

  var text: String {
    switch self {
    case .noPaint: "none"
    case .currentColor: "currentColor"
    case .color(let color): color
    case .url(let id): "url(#\(cssIdentifier(id.value)))"
    }
  }

  /// The id `.url` names, for the page check (decision 33).
  var ids: [ID] {
    if case .url(let id) = self { [id] } else { [] }
  }
}

/// `stroke-linecap`'s keywords.
public enum StrokeLinecap: String, Sendable {
  case butt
  case round
  case square
}

/// `stroke-linejoin`'s keywords.
public enum StrokeLinejoin: String, Sendable {
  case miter
  case miterClip = "miter-clip"
  case round
  case bevel
  case arcs
}

/// `viewBox`: the user-space rectangle the drawing maps to its box.
public struct ViewBox: Hashable, Sendable {
  let minX: Double
  let minY: Double
  let width: Double
  let height: Double

  public init(minX: Double, minY: Double, width: Double, height: Double) {
    self.minX = minX
    self.minY = minY
    self.width = width
    self.height = height
  }

  var text: String {
    [minX, minY, width, height].map(svgNumber).joined(separator: " ")
  }
}

/// A length (decision 30): an `svg`'s `width` and `height`, a `line`'s ends. A plain number, user units (the page's
/// CSS pixels on an `svg`); a number of ems, so an icon takes its text's size (`.em(1)`, every Lucide icon); a percent
/// of the box it is drawn in (`.percent(100)`, a chart's grid line across a plot of no `viewBox`). No `.px`: a plain
/// number is one.
public enum SVGLength: Hashable, Sendable {
  case number(Double)
  case em(Double)
  case percent(Double)

  var amount: Double {
    switch self {
    case .number(let amount), .em(let amount), .percent(let amount): amount
    }
  }

  var text: String {
    switch self {
    case .number(let amount): svgNumber(amount)
    case .em(let amount): svgNumber(amount) + "em"
    case .percent(let amount): svgNumber(amount) + "%"
    }
  }
}

/// `preserveAspectRatio`: how a drawing with a `viewBox` fits its box. `noAlignment` is SVG's `none` (decision 26),
/// which stretches it to the box; `align` places it, uniformly scaled, by its alignment, meeting or slicing the box.
public enum PreserveAspectRatio: Hashable, Sendable {
  case noAlignment
  case align(SVGAlignment, SVGMeetOrSlice)

  var text: String {
    switch self {
    case .noAlignment: "none"
    case .align(let alignment, let meetOrSlice): "\(alignment.rawValue) \(meetOrSlice.rawValue)"
    }
  }
}

/// `preserveAspectRatio`'s alignments: which of the drawing's x and y edges or middles meet the box's.
public enum SVGAlignment: String, Hashable, Sendable {
  case xMinYMin, xMidYMin, xMaxYMin
  case xMinYMid, xMidYMid, xMaxYMid
  case xMinYMax, xMidYMax, xMaxYMax
}

/// `preserveAspectRatio`'s scaling: the whole drawing inside the box (`meet`), or the box covered and the drawing cut
/// (`slice`).
public enum SVGMeetOrSlice: String, Hashable, Sendable {
  case meet
  case slice
}

/// What every element of the subset takes beside its own: its id, classes, the presentation attributes that draw a
/// stroked icon, `data-*` and the escape hatch (decision 28).
struct SVGCommon: Sendable {
  let id: ID?
  let `class`: [Class]
  let fill: Paint?
  let stroke: Paint?
  let strokeWidth: Double?
  let strokeLinecap: StrokeLinecap?
  let strokeLinejoin: StrokeLinejoin?
  let dataset: [DataAttribute]
  let attributes: [Attribute]
  /// Where the element was written (decision 32).
  let site: CallSite

  /// Traps, naming the caller's line, on what `checkUntyped` refuses, an id or a class the specification refuses, and
  /// a number among the element's that is not finite.
  init(
    element: StaticString, typed: Set<String>, id: ID?, class: [Class], fill: Paint? = nil,
    stroke: Paint? = nil, strokeWidth: Double? = nil, strokeLinecap: StrokeLinecap? = nil,
    strokeLinejoin: StrokeLinejoin? = nil, dataset: [DataAttribute], attributes: [Attribute],
    aria: Bool = false, numbers: [Double?] = [], site: CallSite
  ) {
    checkUntyped(
      attributes, dataset: dataset, element: element, typed: typed, globals: svgTypedNames,
      aria: aria, at: site)
    id?.check(at: site)
    for name in `class` {
      name.check(at: site)
    }
    for paint in [fill, stroke] {
      if case .url(let id) = paint { id.check(at: site) }
    }
    for number in numbers + [strokeWidth] {
      if let number {
        site.require(number.isFinite, "\(element) number \(number): give a finite number")
      }
    }
    self.site = site
    self.id = id
    self.class = `class`
    self.fill = fill
    self.stroke = stroke
    self.strokeWidth = strokeWidth
    self.strokeLinecap = strokeLinecap
    self.strokeLinejoin = strokeLinejoin
    self.dataset = dataset
    self.attributes = attributes
  }

  func render<Writer: AttributeWriter & ~Copyable>(
    into writer: inout Writer, role: Role? = nil, aria: ARIA? = nil
  ) {
    writer.reference("id", id)
    writer.classes(`class`)
    writer.attribute("fill", fill?.text)
    writer.namedIDs("fill", fill?.ids ?? [])
    writer.attribute("stroke", stroke?.text)
    writer.namedIDs("stroke", stroke?.ids ?? [])
    writer.attribute("stroke-width", strokeWidth.map(svgNumber))
    writer.keyword("stroke-linecap", strokeLinecap)
    writer.keyword("stroke-linejoin", strokeLinejoin)
    writer.keyword("role", role)
    aria?.render(into: &writer)
    for attribute in dataset {
      attribute.render(into: &writer)
    }
    for attribute in attributes {
      attribute.render(into: &writer)
    }
  }
}

/// The attributes every element of the subset types, which `attributes:` refuses on each.
private let svgTypedNames: Set<String> = [
  "id", "class", "fill", "stroke", "stroke-width", "stroke-linecap", "stroke-linejoin", "xmlns",
]

/// `<svg>`: an SVG drawing, phrasing content in HTML (embedded content), writing `xmlns` itself. ARIA in HTML allows
/// it any role and `aria-*`: an icon beside its text is `aria: ARIA(hidden: true)`, one alone `role: .img` with a
/// label.
public struct SVG: Phrasing, WalkedNode {
  let storage: Storage

  public init(
    viewBox: ViewBox? = nil,
    preserveAspectRatio: PreserveAspectRatio? = nil,
    width: SVGLength? = nil,
    height: SVGLength? = nil,
    fill: Paint? = nil,
    stroke: Paint? = nil,
    strokeWidth: Double? = nil,
    strokeLinecap: StrokeLinecap? = nil,
    strokeLinejoin: StrokeLinejoin? = nil,
    id: ID? = nil,
    class: [Class] = [],
    role: Role? = nil,
    aria: ARIA? = nil,
    dataset: [DataAttribute] = [],
    attributes: [Attribute] = [],
    children: [any SVGContent] = [],
    fileID: StaticString = #fileID,
    line: UInt = #line
  ) {
    let site = CallSite(fileID: fileID, line: line)
    let common = SVGCommon(
      element: "SVG", typed: ["viewBox", "preserveAspectRatio", "width", "height"], id: id,
      class: `class`, fill: fill,
      stroke: stroke, strokeWidth: strokeWidth, strokeLinecap: strokeLinecap,
      strokeLinejoin: strokeLinejoin, dataset: dataset, attributes: attributes, aria: true,
      numbers: [
        width?.amount, height?.amount, viewBox?.minX, viewBox?.minY, viewBox?.width,
        viewBox?.height,
      ],
      site: site)
    storage = Storage(
      viewBox: viewBox, preserveAspectRatio: preserveAspectRatio, width: width, height: height,
      role: role, aria: aria, common: common, children: children)
  }

  public func render(into writer: inout HTMLWriter) {
    storage.render(into: &writer)
  }

  func walk(_ walker: inout PageWalker) {
    storage.walk(&walker)
  }

  /// What the element holds, behind one reference (decision 31).
  final class Storage: Sendable {
    let viewBox: ViewBox?
    let preserveAspectRatio: PreserveAspectRatio?
    let width: SVGLength?
    let height: SVGLength?
    let role: Role?
    let aria: ARIA?
    let common: SVGCommon
    let children: [any SVGContent]

    init(
      viewBox: ViewBox?, preserveAspectRatio: PreserveAspectRatio?, width: SVGLength?,
      height: SVGLength?, role: Role?, aria: ARIA?, common: SVGCommon, children: [any SVGContent]
    ) {
      self.viewBox = viewBox
      self.preserveAspectRatio = preserveAspectRatio
      self.width = width
      self.height = height
      self.role = role
      self.aria = aria
      self.common = common
      self.children = children
    }

    func renderAttributes<Writer: AttributeWriter & ~Copyable>(into writer: inout Writer) {
      writer.attribute("xmlns", "http://www.w3.org/2000/svg")
      writer.attribute("width", width?.text)
      writer.attribute("height", height?.text)
      writer.attribute("viewBox", viewBox?.text)
      writer.attribute("preserveAspectRatio", preserveAspectRatio?.text)
      common.render(into: &writer, role: role, aria: aria)
    }

    func render(into writer: inout HTMLWriter) {
      writer.startTag("svg")
      renderAttributes(into: &writer)
      writer.markup(">")
      for child in children {
        child.render(into: &writer)
      }
      writer.endTag("svg")
    }

    func walk(_ walker: inout PageWalker) {
      var attributes = ElementAttributes()
      renderAttributes(into: &attributes)
      walker.enter("svg", attributes, at: common.site)
      for child in children {
        walker.visit(child)
      }
      walker.exit()
    }
  }
}

/// `<g>`: a group, whose presentation attributes its children inherit.
public struct G: SVGContent, WalkedNode {
  let storage: Storage

  public init(
    fill: Paint? = nil,
    stroke: Paint? = nil,
    strokeWidth: Double? = nil,
    strokeLinecap: StrokeLinecap? = nil,
    strokeLinejoin: StrokeLinejoin? = nil,
    id: ID? = nil,
    class: [Class] = [],
    dataset: [DataAttribute] = [],
    attributes: [Attribute] = [],
    children: [any SVGContent] = [],
    fileID: StaticString = #fileID,
    line: UInt = #line
  ) {
    let site = CallSite(fileID: fileID, line: line)
    let common = SVGCommon(
      element: "G", typed: [], id: id, class: `class`, fill: fill, stroke: stroke,
      strokeWidth: strokeWidth, strokeLinecap: strokeLinecap, strokeLinejoin: strokeLinejoin,
      dataset: dataset, attributes: attributes, site: site)
    storage = Storage(common: common, children: children)
  }

  public func render(into writer: inout HTMLWriter) {
    storage.render(into: &writer)
  }

  func walk(_ walker: inout PageWalker) {
    storage.walk(&walker)
  }

  /// What the element holds, behind one reference (decision 31).
  final class Storage: Sendable {
    let common: SVGCommon
    let children: [any SVGContent]

    init(common: SVGCommon, children: [any SVGContent]) {
      self.common = common
      self.children = children
    }

    func renderAttributes<Writer: AttributeWriter & ~Copyable>(into writer: inout Writer) {
      common.render(into: &writer)
    }

    func render(into writer: inout HTMLWriter) {
      writer.startTag("g")
      renderAttributes(into: &writer)
      writer.markup(">")
      for child in children {
        child.render(into: &writer)
      }
      writer.endTag("g")
    }

    func walk(_ walker: inout PageWalker) {
      var attributes = ElementAttributes()
      renderAttributes(into: &attributes)
      walker.enter("g", attributes, at: common.site)
      for child in children {
        walker.visit(child)
      }
      walker.exit()
    }
  }
}

/// `<defs>`: elements drawn only where referred to (a gradient, a symbol for `Use`).
public struct Defs: SVGContent, WalkedNode {
  let storage: Storage

  public init(
    id: ID? = nil,
    class: [Class] = [],
    dataset: [DataAttribute] = [],
    attributes: [Attribute] = [],
    children: [any SVGContent] = [],
    fileID: StaticString = #fileID,
    line: UInt = #line
  ) {
    let site = CallSite(fileID: fileID, line: line)
    let common = SVGCommon(
      element: "Defs", typed: [], id: id, class: `class`, dataset: dataset, attributes: attributes,
      site: site)
    storage = Storage(common: common, children: children)
  }

  public func render(into writer: inout HTMLWriter) {
    storage.render(into: &writer)
  }

  func walk(_ walker: inout PageWalker) {
    storage.walk(&walker)
  }

  /// What the element holds, behind one reference (decision 31).
  final class Storage: Sendable {
    let common: SVGCommon
    let children: [any SVGContent]

    init(common: SVGCommon, children: [any SVGContent]) {
      self.common = common
      self.children = children
    }

    func renderAttributes<Writer: AttributeWriter & ~Copyable>(into writer: inout Writer) {
      common.render(into: &writer)
    }

    func render(into writer: inout HTMLWriter) {
      writer.startTag("defs")
      renderAttributes(into: &writer)
      writer.markup(">")
      for child in children {
        child.render(into: &writer)
      }
      writer.endTag("defs")
    }

    func walk(_ walker: inout PageWalker) {
      var attributes = ElementAttributes()
      renderAttributes(into: &attributes)
      walker.enter("defs", attributes, at: common.site)
      for child in children {
        walker.visit(child)
      }
      walker.exit()
    }
  }
}

/// `<title>` in SVG: the accessible name of the drawing or group it stands in, so `Words` (decision 42). Named apart
/// from HTML's `title`, which `Head` writes.
public struct SVGTitle: SVGContent, WalkedNode {
  let text: Words
  /// Where the element was written (decision 32).
  let site: CallSite

  public init(text: Words, fileID: StaticString = #fileID, line: UInt = #line) {
    site = CallSite(fileID: fileID, line: line)
    text.check(at: site)
    self.text = text
  }

  public func render(into writer: inout HTMLWriter) {
    writer.startTag("title")
    writer.markup(">")
    writer.text(text.text)
    writer.endTag("title")
  }

  func walk(_ walker: inout PageWalker) {
    walker.enter("title", ElementAttributes(), at: site)
    walker.text(text.text)
    walker.exit()
  }
}

/// `<path>`: a shape drawn from path data (`d`, a grammar of its own: `"M5 12h14"`).
public struct Path: SVGContent, WalkedNode {
  let storage: Storage

  public init(
    d: String,
    fill: Paint? = nil,
    stroke: Paint? = nil,
    strokeWidth: Double? = nil,
    strokeLinecap: StrokeLinecap? = nil,
    strokeLinejoin: StrokeLinejoin? = nil,
    id: ID? = nil,
    class: [Class] = [],
    dataset: [DataAttribute] = [],
    attributes: [Attribute] = [],
    fileID: StaticString = #fileID,
    line: UInt = #line
  ) {
    let site = CallSite(fileID: fileID, line: line)
    let common = SVGCommon(
      element: "Path", typed: ["d"], id: id, class: `class`, fill: fill, stroke: stroke,
      strokeWidth: strokeWidth, strokeLinecap: strokeLinecap, strokeLinejoin: strokeLinejoin,
      dataset: dataset, attributes: attributes, site: site)
    storage = Storage(d: d, common: common)
  }

  public func render(into writer: inout HTMLWriter) {
    storage.render(into: &writer)
  }

  func walk(_ walker: inout PageWalker) {
    storage.walk(&walker)
  }

  /// What the element holds, behind one reference (decision 31).
  final class Storage: Sendable {
    let d: String
    let common: SVGCommon

    init(d: String, common: SVGCommon) {
      self.d = d
      self.common = common
    }

    func renderAttributes<Writer: AttributeWriter & ~Copyable>(into writer: inout Writer) {
      writer.attribute("d", d)
      common.render(into: &writer)
    }

    func render(into writer: inout HTMLWriter) {
      writer.startTag("path")
      renderAttributes(into: &writer)
      writer.markup("/>")
    }

    func walk(_ walker: inout PageWalker) {
      var attributes = ElementAttributes()
      renderAttributes(into: &attributes)
      walker.enter("path", attributes, at: common.site)
      walker.exit()
    }
  }
}

/// `<circle>`: its centre (0 when absent) and its radius.
public struct Circle: SVGContent, WalkedNode {
  let storage: Storage

  public init(
    cx: Double? = nil,
    cy: Double? = nil,
    r: Double,
    fill: Paint? = nil,
    stroke: Paint? = nil,
    strokeWidth: Double? = nil,
    strokeLinecap: StrokeLinecap? = nil,
    strokeLinejoin: StrokeLinejoin? = nil,
    id: ID? = nil,
    class: [Class] = [],
    dataset: [DataAttribute] = [],
    attributes: [Attribute] = [],
    fileID: StaticString = #fileID,
    line: UInt = #line
  ) {
    let site = CallSite(fileID: fileID, line: line)
    let common = SVGCommon(
      element: "Circle", typed: ["cx", "cy", "r"], id: id, class: `class`, fill: fill,
      stroke: stroke, strokeWidth: strokeWidth, strokeLinecap: strokeLinecap,
      strokeLinejoin: strokeLinejoin, dataset: dataset, attributes: attributes,
      numbers: [cx, cy, r], site: site)
    storage = Storage(cx: cx, cy: cy, r: r, common: common)
  }

  public func render(into writer: inout HTMLWriter) {
    storage.render(into: &writer)
  }

  func walk(_ walker: inout PageWalker) {
    storage.walk(&walker)
  }

  /// What the element holds, behind one reference (decision 31).
  final class Storage: Sendable {
    let cx: Double?
    let cy: Double?
    let r: Double
    let common: SVGCommon

    init(cx: Double?, cy: Double?, r: Double, common: SVGCommon) {
      self.cx = cx
      self.cy = cy
      self.r = r
      self.common = common
    }

    func renderAttributes<Writer: AttributeWriter & ~Copyable>(into writer: inout Writer) {
      writer.attribute("cx", cx.map(svgNumber))
      writer.attribute("cy", cy.map(svgNumber))
      writer.attribute("r", svgNumber(r))
      common.render(into: &writer)
    }

    func render(into writer: inout HTMLWriter) {
      writer.startTag("circle")
      renderAttributes(into: &writer)
      writer.markup("/>")
    }

    func walk(_ walker: inout PageWalker) {
      var attributes = ElementAttributes()
      renderAttributes(into: &attributes)
      walker.enter("circle", attributes, at: common.site)
      walker.exit()
    }
  }
}

/// `<ellipse>`: its centre (0 when absent) and its two radii.
public struct Ellipse: SVGContent, WalkedNode {
  let storage: Storage

  public init(
    cx: Double? = nil,
    cy: Double? = nil,
    rx: Double,
    ry: Double,
    fill: Paint? = nil,
    stroke: Paint? = nil,
    strokeWidth: Double? = nil,
    strokeLinecap: StrokeLinecap? = nil,
    strokeLinejoin: StrokeLinejoin? = nil,
    id: ID? = nil,
    class: [Class] = [],
    dataset: [DataAttribute] = [],
    attributes: [Attribute] = [],
    fileID: StaticString = #fileID,
    line: UInt = #line
  ) {
    let site = CallSite(fileID: fileID, line: line)
    let common = SVGCommon(
      element: "Ellipse", typed: ["cx", "cy", "rx", "ry"], id: id, class: `class`, fill: fill,
      stroke: stroke, strokeWidth: strokeWidth, strokeLinecap: strokeLinecap,
      strokeLinejoin: strokeLinejoin, dataset: dataset, attributes: attributes,
      numbers: [cx, cy, rx, ry], site: site)
    storage = Storage(cx: cx, cy: cy, rx: rx, ry: ry, common: common)
  }

  public func render(into writer: inout HTMLWriter) {
    storage.render(into: &writer)
  }

  func walk(_ walker: inout PageWalker) {
    storage.walk(&walker)
  }

  /// What the element holds, behind one reference (decision 31).
  final class Storage: Sendable {
    let cx: Double?
    let cy: Double?
    let rx: Double
    let ry: Double
    let common: SVGCommon

    init(cx: Double?, cy: Double?, rx: Double, ry: Double, common: SVGCommon) {
      self.cx = cx
      self.cy = cy
      self.rx = rx
      self.ry = ry
      self.common = common
    }

    func renderAttributes<Writer: AttributeWriter & ~Copyable>(into writer: inout Writer) {
      writer.attribute("cx", cx.map(svgNumber))
      writer.attribute("cy", cy.map(svgNumber))
      writer.attribute("rx", svgNumber(rx))
      writer.attribute("ry", svgNumber(ry))
      common.render(into: &writer)
    }

    func render(into writer: inout HTMLWriter) {
      writer.startTag("ellipse")
      renderAttributes(into: &writer)
      writer.markup("/>")
    }

    func walk(_ walker: inout PageWalker) {
      var attributes = ElementAttributes()
      renderAttributes(into: &attributes)
      walker.enter("ellipse", attributes, at: common.site)
      walker.exit()
    }
  }
}

/// `<rect>`: its corner (0 when absent), its size, and its corner radii.
public struct Rect: SVGContent, WalkedNode {
  let storage: Storage

  public init(
    x: Double? = nil,
    y: Double? = nil,
    width: Double,
    height: Double,
    rx: Double? = nil,
    ry: Double? = nil,
    fill: Paint? = nil,
    stroke: Paint? = nil,
    strokeWidth: Double? = nil,
    strokeLinecap: StrokeLinecap? = nil,
    strokeLinejoin: StrokeLinejoin? = nil,
    id: ID? = nil,
    class: [Class] = [],
    dataset: [DataAttribute] = [],
    attributes: [Attribute] = [],
    fileID: StaticString = #fileID,
    line: UInt = #line
  ) {
    let site = CallSite(fileID: fileID, line: line)
    let common = SVGCommon(
      element: "Rect", typed: ["x", "y", "width", "height", "rx", "ry"], id: id, class: `class`,
      fill: fill, stroke: stroke, strokeWidth: strokeWidth, strokeLinecap: strokeLinecap,
      strokeLinejoin: strokeLinejoin, dataset: dataset, attributes: attributes,
      numbers: [x, y, width, height, rx, ry], site: site)
    storage = Storage(x: x, y: y, width: width, height: height, rx: rx, ry: ry, common: common)
  }

  public func render(into writer: inout HTMLWriter) {
    storage.render(into: &writer)
  }

  func walk(_ walker: inout PageWalker) {
    storage.walk(&walker)
  }

  /// What the element holds, behind one reference (decision 31).
  final class Storage: Sendable {
    let x: Double?
    let y: Double?
    let width: Double
    let height: Double
    let rx: Double?
    let ry: Double?
    let common: SVGCommon

    init(
      x: Double?, y: Double?, width: Double, height: Double, rx: Double?, ry: Double?,
      common: SVGCommon
    ) {
      self.x = x
      self.y = y
      self.width = width
      self.height = height
      self.rx = rx
      self.ry = ry
      self.common = common
    }

    func renderAttributes<Writer: AttributeWriter & ~Copyable>(into writer: inout Writer) {
      writer.attribute("x", x.map(svgNumber))
      writer.attribute("y", y.map(svgNumber))
      writer.attribute("width", svgNumber(width))
      writer.attribute("height", svgNumber(height))
      writer.attribute("rx", rx.map(svgNumber))
      writer.attribute("ry", ry.map(svgNumber))
      common.render(into: &writer)
    }

    func render(into writer: inout HTMLWriter) {
      writer.startTag("rect")
      renderAttributes(into: &writer)
      writer.markup("/>")
    }

    func walk(_ walker: inout PageWalker) {
      var attributes = ElementAttributes()
      renderAttributes(into: &attributes)
      walker.enter("rect", attributes, at: common.site)
      walker.exit()
    }
  }
}

/// `<line>`: from (x1, y1) to (x2, y2), each 0 when absent; each a length, so a line across its box ends at
/// `.percent(100)`.
public struct Line: SVGContent, WalkedNode {
  let storage: Storage

  public init(
    x1: SVGLength? = nil,
    y1: SVGLength? = nil,
    x2: SVGLength? = nil,
    y2: SVGLength? = nil,
    stroke: Paint? = nil,
    strokeWidth: Double? = nil,
    strokeLinecap: StrokeLinecap? = nil,
    id: ID? = nil,
    class: [Class] = [],
    dataset: [DataAttribute] = [],
    attributes: [Attribute] = [],
    fileID: StaticString = #fileID,
    line: UInt = #line
  ) {
    let site = CallSite(fileID: fileID, line: line)
    let common = SVGCommon(
      element: "Line", typed: ["x1", "y1", "x2", "y2"], id: id, class: `class`, stroke: stroke,
      strokeWidth: strokeWidth, strokeLinecap: strokeLinecap, dataset: dataset,
      attributes: attributes, numbers: [x1?.amount, y1?.amount, x2?.amount, y2?.amount], site: site)
    storage = Storage(x1: x1, y1: y1, x2: x2, y2: y2, common: common)
  }

  public func render(into writer: inout HTMLWriter) {
    storage.render(into: &writer)
  }

  func walk(_ walker: inout PageWalker) {
    storage.walk(&walker)
  }

  /// What the element holds, behind one reference (decision 31).
  final class Storage: Sendable {
    let x1: SVGLength?
    let y1: SVGLength?
    let x2: SVGLength?
    let y2: SVGLength?
    let common: SVGCommon

    init(
      x1: SVGLength?, y1: SVGLength?, x2: SVGLength?, y2: SVGLength?, common: SVGCommon
    ) {
      self.x1 = x1
      self.y1 = y1
      self.x2 = x2
      self.y2 = y2
      self.common = common
    }

    func renderAttributes<Writer: AttributeWriter & ~Copyable>(into writer: inout Writer) {
      writer.attribute("x1", x1?.text)
      writer.attribute("y1", y1?.text)
      writer.attribute("x2", x2?.text)
      writer.attribute("y2", y2?.text)
      common.render(into: &writer)
    }

    func render(into writer: inout HTMLWriter) {
      writer.startTag("line")
      renderAttributes(into: &writer)
      writer.markup("/>")
    }

    func walk(_ walker: inout PageWalker) {
      var attributes = ElementAttributes()
      renderAttributes(into: &attributes)
      walker.enter("line", attributes, at: common.site)
      walker.exit()
    }
  }
}

/// `<polyline>`: an open shape through its points (`"4 12 12 4 20 12"`, a grammar of its own).
public struct Polyline: SVGContent, WalkedNode {
  let storage: Storage

  public init(
    points: String,
    fill: Paint? = nil,
    stroke: Paint? = nil,
    strokeWidth: Double? = nil,
    strokeLinecap: StrokeLinecap? = nil,
    strokeLinejoin: StrokeLinejoin? = nil,
    id: ID? = nil,
    class: [Class] = [],
    dataset: [DataAttribute] = [],
    attributes: [Attribute] = [],
    fileID: StaticString = #fileID,
    line: UInt = #line
  ) {
    let site = CallSite(fileID: fileID, line: line)
    let common = SVGCommon(
      element: "Polyline", typed: ["points"], id: id, class: `class`, fill: fill, stroke: stroke,
      strokeWidth: strokeWidth, strokeLinecap: strokeLinecap, strokeLinejoin: strokeLinejoin,
      dataset: dataset, attributes: attributes, site: site)
    storage = Storage(points: points, common: common)
  }

  public func render(into writer: inout HTMLWriter) {
    storage.render(into: &writer)
  }

  func walk(_ walker: inout PageWalker) {
    storage.walk(&walker)
  }

  /// What the element holds, behind one reference (decision 31).
  final class Storage: Sendable {
    let points: String
    let common: SVGCommon

    init(points: String, common: SVGCommon) {
      self.points = points
      self.common = common
    }

    func renderAttributes<Writer: AttributeWriter & ~Copyable>(into writer: inout Writer) {
      writer.attribute("points", points)
      common.render(into: &writer)
    }

    func render(into writer: inout HTMLWriter) {
      writer.startTag("polyline")
      renderAttributes(into: &writer)
      writer.markup("/>")
    }

    func walk(_ walker: inout PageWalker) {
      var attributes = ElementAttributes()
      renderAttributes(into: &attributes)
      walker.enter("polyline", attributes, at: common.site)
      walker.exit()
    }
  }
}

/// `<polygon>`: a closed shape through its points.
public struct Polygon: SVGContent, WalkedNode {
  let storage: Storage

  public init(
    points: String,
    fill: Paint? = nil,
    stroke: Paint? = nil,
    strokeWidth: Double? = nil,
    strokeLinecap: StrokeLinecap? = nil,
    strokeLinejoin: StrokeLinejoin? = nil,
    id: ID? = nil,
    class: [Class] = [],
    dataset: [DataAttribute] = [],
    attributes: [Attribute] = [],
    fileID: StaticString = #fileID,
    line: UInt = #line
  ) {
    let site = CallSite(fileID: fileID, line: line)
    let common = SVGCommon(
      element: "Polygon", typed: ["points"], id: id, class: `class`, fill: fill, stroke: stroke,
      strokeWidth: strokeWidth, strokeLinecap: strokeLinecap, strokeLinejoin: strokeLinejoin,
      dataset: dataset, attributes: attributes, site: site)
    storage = Storage(points: points, common: common)
  }

  public func render(into writer: inout HTMLWriter) {
    storage.render(into: &writer)
  }

  func walk(_ walker: inout PageWalker) {
    storage.walk(&walker)
  }

  /// What the element holds, behind one reference (decision 31).
  final class Storage: Sendable {
    let points: String
    let common: SVGCommon

    init(points: String, common: SVGCommon) {
      self.points = points
      self.common = common
    }

    func renderAttributes<Writer: AttributeWriter & ~Copyable>(into writer: inout Writer) {
      writer.attribute("points", points)
      common.render(into: &writer)
    }

    func render(into writer: inout HTMLWriter) {
      writer.startTag("polygon")
      renderAttributes(into: &writer)
      writer.markup("/>")
    }

    func walk(_ walker: inout PageWalker) {
      var attributes = ElementAttributes()
      renderAttributes(into: &attributes)
      walker.enter("polygon", attributes, at: common.site)
      walker.exit()
    }
  }
}

/// `<use>`: a copy of the element `href` names (`"#icon-close"`, `"/icons.svg#close"`).
public struct Use: SVGContent, WalkedNode {
  let storage: Storage

  public init(
    href: URLValue,
    x: Double? = nil,
    y: Double? = nil,
    width: Double? = nil,
    height: Double? = nil,
    fill: Paint? = nil,
    stroke: Paint? = nil,
    strokeWidth: Double? = nil,
    strokeLinecap: StrokeLinecap? = nil,
    strokeLinejoin: StrokeLinejoin? = nil,
    id: ID? = nil,
    class: [Class] = [],
    dataset: [DataAttribute] = [],
    attributes: [Attribute] = [],
    fileID: StaticString = #fileID,
    line: UInt = #line
  ) {
    let site = CallSite(fileID: fileID, line: line)
    let common = SVGCommon(
      element: "Use", typed: ["href", "x", "y", "width", "height"], id: id, class: `class`,
      fill: fill, stroke: stroke, strokeWidth: strokeWidth, strokeLinecap: strokeLinecap,
      strokeLinejoin: strokeLinejoin, dataset: dataset, attributes: attributes,
      numbers: [x, y, width, height], site: site)
    storage = Storage(href: href, x: x, y: y, width: width, height: height, common: common)
  }

  public func render(into writer: inout HTMLWriter) {
    storage.render(into: &writer)
  }

  func walk(_ walker: inout PageWalker) {
    storage.walk(&walker)
  }

  /// What the element holds, behind one reference (decision 31).
  final class Storage: Sendable {
    let href: URLValue
    let x: Double?
    let y: Double?
    let width: Double?
    let height: Double?
    let common: SVGCommon

    init(href: URLValue, x: Double?, y: Double?, width: Double?, height: Double?, common: SVGCommon)
    {
      self.href = href
      self.x = x
      self.y = y
      self.width = width
      self.height = height
      self.common = common
    }

    func renderAttributes<Writer: AttributeWriter & ~Copyable>(into writer: inout Writer) {
      writer.url("href", href)
      writer.attribute("x", x.map(svgNumber))
      writer.attribute("y", y.map(svgNumber))
      writer.attribute("width", width.map(svgNumber))
      writer.attribute("height", height.map(svgNumber))
      common.render(into: &writer)
    }

    func render(into writer: inout HTMLWriter) {
      writer.startTag("use")
      renderAttributes(into: &writer)
      writer.markup("/>")
    }

    func walk(_ walker: inout PageWalker) {
      var attributes = ElementAttributes()
      renderAttributes(into: &attributes)
      walker.enter("use", attributes, at: common.site)
      walker.exit()
    }
  }
}

// An SVG element inside SVG alone: given where flow content stands, the compiler names where it goes (decision 5).
@available(*, unavailable, message: "G is SVG content: put it in SVG, G or Defs")
extension G: Flow {}
@available(*, unavailable, message: "Defs is SVG content: put it in SVG or G")
extension Defs: Flow {}
@available(*, unavailable, message: "SVGTitle is SVG content: put it in SVG or G")
extension SVGTitle: Flow {}
@available(*, unavailable, message: "Path is SVG content: put it in SVG, G or Defs")
extension Path: Flow {}
@available(*, unavailable, message: "Circle is SVG content: put it in SVG, G or Defs")
extension Circle: Flow {}
@available(*, unavailable, message: "Ellipse is SVG content: put it in SVG, G or Defs")
extension Ellipse: Flow {}
@available(*, unavailable, message: "Rect is SVG content: put it in SVG, G or Defs")
extension Rect: Flow {}
@available(*, unavailable, message: "Line is SVG content: put it in SVG, G or Defs")
extension Line: Flow {}
@available(*, unavailable, message: "Polyline is SVG content: put it in SVG, G or Defs")
extension Polyline: Flow {}
@available(*, unavailable, message: "Polygon is SVG content: put it in SVG, G or Defs")
extension Polygon: Flow {}
@available(*, unavailable, message: "Use is SVG content: put it in SVG, G or Defs")
extension Use: Flow {}

/// A number as SVG writes it: a whole one without `.0` (`24`), any other as Swift's shortest round-trip form
/// (`1.5`, `1e-05`, both in SVG's number grammar). A value that is not finite is refused by the element's init, which
/// names the caller's line (decision 32); this trap is the backstop.
func svgNumber(_ value: Double) -> String {
  precondition(value.isFinite, "SVG number \(value): give a finite number")
  if value == value.rounded() && abs(value) < 1e15 {
    return String(Int64(value))
  }
  return value.description
}
