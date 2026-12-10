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

  init(
    element: StaticString, typed: Set<String>, id: ID?, class: [Class], fill: Paint? = nil,
    stroke: Paint? = nil, strokeWidth: Double? = nil, strokeLinecap: StrokeLinecap? = nil,
    strokeLinejoin: StrokeLinejoin? = nil, dataset: [DataAttribute], attributes: [Attribute],
    aria: Bool = false
  ) {
    checkUntyped(
      attributes, dataset: dataset, element: element, typed: typed, globals: svgTypedNames,
      aria: aria)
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

  func render(into writer: inout HTMLWriter, role: Role? = nil, aria: ARIA? = nil) {
    writer.reference("id", id)
    writer.classes(`class`)
    writer.attribute("fill", fill?.text)
    writer.attribute("stroke", stroke?.text)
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
public struct SVG: Phrasing {
  let viewBox: ViewBox?
  let width: Double?
  let height: Double?
  let role: Role?
  let aria: ARIA?
  let common: SVGCommon
  let children: [any SVGContent]

  public init(
    viewBox: ViewBox? = nil,
    width: Double? = nil,
    height: Double? = nil,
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
    children: [any SVGContent] = []
  ) {
    self.viewBox = viewBox
    self.width = width
    self.height = height
    self.role = role
    self.aria = aria
    common = SVGCommon(
      element: "SVG", typed: ["viewBox", "width", "height"], id: id, class: `class`, fill: fill,
      stroke: stroke, strokeWidth: strokeWidth, strokeLinecap: strokeLinecap,
      strokeLinejoin: strokeLinejoin, dataset: dataset, attributes: attributes, aria: true)
    self.children = children
  }

  public func render(into writer: inout HTMLWriter) {
    writer.startTag("svg")
    writer.markup(" xmlns=\"http://www.w3.org/2000/svg\"")
    writer.attribute("width", width.map(svgNumber))
    writer.attribute("height", height.map(svgNumber))
    writer.attribute("viewBox", viewBox?.text)
    common.render(into: &writer, role: role, aria: aria)
    writer.markup(">")
    for child in children {
      child.render(into: &writer)
    }
    writer.endTag("svg")
  }
}

/// `<g>`: a group, whose presentation attributes its children inherit.
public struct G: SVGContent {
  let common: SVGCommon
  let children: [any SVGContent]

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
    children: [any SVGContent] = []
  ) {
    common = SVGCommon(
      element: "G", typed: [], id: id, class: `class`, fill: fill, stroke: stroke,
      strokeWidth: strokeWidth, strokeLinecap: strokeLinecap, strokeLinejoin: strokeLinejoin,
      dataset: dataset, attributes: attributes)
    self.children = children
  }

  public func render(into writer: inout HTMLWriter) {
    writer.startTag("g")
    common.render(into: &writer)
    writer.markup(">")
    for child in children {
      child.render(into: &writer)
    }
    writer.endTag("g")
  }
}

/// `<defs>`: elements drawn only where referred to (a gradient, a symbol for `Use`).
public struct Defs: SVGContent {
  let common: SVGCommon
  let children: [any SVGContent]

  public init(
    id: ID? = nil,
    class: [Class] = [],
    dataset: [DataAttribute] = [],
    attributes: [Attribute] = [],
    children: [any SVGContent] = []
  ) {
    common = SVGCommon(
      element: "Defs", typed: [], id: id, class: `class`, dataset: dataset, attributes: attributes)
    self.children = children
  }

  public func render(into writer: inout HTMLWriter) {
    writer.startTag("defs")
    common.render(into: &writer)
    writer.markup(">")
    for child in children {
      child.render(into: &writer)
    }
    writer.endTag("defs")
  }
}

/// `<title>` in SVG: the accessible name of the drawing or group it stands in. Named apart from HTML's `title`,
/// which `Head` writes.
public struct SVGTitle: SVGContent {
  let text: String

  public init(text: String) {
    self.text = text
  }

  public func render(into writer: inout HTMLWriter) {
    writer.startTag("title")
    writer.markup(">")
    writer.text(text)
    writer.endTag("title")
  }
}

/// `<path>`: a shape drawn from path data (`d`, a grammar of its own: `"M5 12h14"`).
public struct Path: SVGContent {
  let d: String
  let common: SVGCommon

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
    attributes: [Attribute] = []
  ) {
    self.d = d
    common = SVGCommon(
      element: "Path", typed: ["d"], id: id, class: `class`, fill: fill, stroke: stroke,
      strokeWidth: strokeWidth, strokeLinecap: strokeLinecap, strokeLinejoin: strokeLinejoin,
      dataset: dataset, attributes: attributes)
  }

  public func render(into writer: inout HTMLWriter) {
    writer.startTag("path")
    writer.attribute("d", d)
    common.render(into: &writer)
    writer.markup("/>")
  }
}

/// `<circle>`: its centre (0 when absent) and its radius.
public struct Circle: SVGContent {
  let cx: Double?
  let cy: Double?
  let r: Double
  let common: SVGCommon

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
    attributes: [Attribute] = []
  ) {
    self.cx = cx
    self.cy = cy
    self.r = r
    common = SVGCommon(
      element: "Circle", typed: ["cx", "cy", "r"], id: id, class: `class`, fill: fill,
      stroke: stroke, strokeWidth: strokeWidth, strokeLinecap: strokeLinecap,
      strokeLinejoin: strokeLinejoin, dataset: dataset, attributes: attributes)
  }

  public func render(into writer: inout HTMLWriter) {
    writer.startTag("circle")
    writer.attribute("cx", cx.map(svgNumber))
    writer.attribute("cy", cy.map(svgNumber))
    writer.attribute("r", svgNumber(r))
    common.render(into: &writer)
    writer.markup("/>")
  }
}

/// `<ellipse>`: its centre (0 when absent) and its two radii.
public struct Ellipse: SVGContent {
  let cx: Double?
  let cy: Double?
  let rx: Double
  let ry: Double
  let common: SVGCommon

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
    attributes: [Attribute] = []
  ) {
    self.cx = cx
    self.cy = cy
    self.rx = rx
    self.ry = ry
    common = SVGCommon(
      element: "Ellipse", typed: ["cx", "cy", "rx", "ry"], id: id, class: `class`, fill: fill,
      stroke: stroke, strokeWidth: strokeWidth, strokeLinecap: strokeLinecap,
      strokeLinejoin: strokeLinejoin, dataset: dataset, attributes: attributes)
  }

  public func render(into writer: inout HTMLWriter) {
    writer.startTag("ellipse")
    writer.attribute("cx", cx.map(svgNumber))
    writer.attribute("cy", cy.map(svgNumber))
    writer.attribute("rx", svgNumber(rx))
    writer.attribute("ry", svgNumber(ry))
    common.render(into: &writer)
    writer.markup("/>")
  }
}

/// `<rect>`: its corner (0 when absent), its size, and its corner radii.
public struct Rect: SVGContent {
  let x: Double?
  let y: Double?
  let width: Double
  let height: Double
  let rx: Double?
  let ry: Double?
  let common: SVGCommon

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
    attributes: [Attribute] = []
  ) {
    self.x = x
    self.y = y
    self.width = width
    self.height = height
    self.rx = rx
    self.ry = ry
    common = SVGCommon(
      element: "Rect", typed: ["x", "y", "width", "height", "rx", "ry"], id: id, class: `class`,
      fill: fill, stroke: stroke, strokeWidth: strokeWidth, strokeLinecap: strokeLinecap,
      strokeLinejoin: strokeLinejoin, dataset: dataset, attributes: attributes)
  }

  public func render(into writer: inout HTMLWriter) {
    writer.startTag("rect")
    writer.attribute("x", x.map(svgNumber))
    writer.attribute("y", y.map(svgNumber))
    writer.attribute("width", svgNumber(width))
    writer.attribute("height", svgNumber(height))
    writer.attribute("rx", rx.map(svgNumber))
    writer.attribute("ry", ry.map(svgNumber))
    common.render(into: &writer)
    writer.markup("/>")
  }
}

/// `<line>`: from (x1, y1) to (x2, y2), each 0 when absent.
public struct Line: SVGContent {
  let x1: Double?
  let y1: Double?
  let x2: Double?
  let y2: Double?
  let common: SVGCommon

  public init(
    x1: Double? = nil,
    y1: Double? = nil,
    x2: Double? = nil,
    y2: Double? = nil,
    stroke: Paint? = nil,
    strokeWidth: Double? = nil,
    strokeLinecap: StrokeLinecap? = nil,
    id: ID? = nil,
    class: [Class] = [],
    dataset: [DataAttribute] = [],
    attributes: [Attribute] = []
  ) {
    self.x1 = x1
    self.y1 = y1
    self.x2 = x2
    self.y2 = y2
    common = SVGCommon(
      element: "Line", typed: ["x1", "y1", "x2", "y2"], id: id, class: `class`, stroke: stroke,
      strokeWidth: strokeWidth, strokeLinecap: strokeLinecap, dataset: dataset,
      attributes: attributes)
  }

  public func render(into writer: inout HTMLWriter) {
    writer.startTag("line")
    writer.attribute("x1", x1.map(svgNumber))
    writer.attribute("y1", y1.map(svgNumber))
    writer.attribute("x2", x2.map(svgNumber))
    writer.attribute("y2", y2.map(svgNumber))
    common.render(into: &writer)
    writer.markup("/>")
  }
}

/// `<polyline>`: an open shape through its points (`"4 12 12 4 20 12"`, a grammar of its own).
public struct Polyline: SVGContent {
  let points: String
  let common: SVGCommon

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
    attributes: [Attribute] = []
  ) {
    self.points = points
    common = SVGCommon(
      element: "Polyline", typed: ["points"], id: id, class: `class`, fill: fill, stroke: stroke,
      strokeWidth: strokeWidth, strokeLinecap: strokeLinecap, strokeLinejoin: strokeLinejoin,
      dataset: dataset, attributes: attributes)
  }

  public func render(into writer: inout HTMLWriter) {
    writer.startTag("polyline")
    writer.attribute("points", points)
    common.render(into: &writer)
    writer.markup("/>")
  }
}

/// `<polygon>`: a closed shape through its points.
public struct Polygon: SVGContent {
  let points: String
  let common: SVGCommon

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
    attributes: [Attribute] = []
  ) {
    self.points = points
    common = SVGCommon(
      element: "Polygon", typed: ["points"], id: id, class: `class`, fill: fill, stroke: stroke,
      strokeWidth: strokeWidth, strokeLinecap: strokeLinecap, strokeLinejoin: strokeLinejoin,
      dataset: dataset, attributes: attributes)
  }

  public func render(into writer: inout HTMLWriter) {
    writer.startTag("polygon")
    writer.attribute("points", points)
    common.render(into: &writer)
    writer.markup("/>")
  }
}

/// `<use>`: a copy of the element `href` names (`"#icon-close"`, `"/icons.svg#close"`).
public struct Use: SVGContent {
  let href: URLValue
  let x: Double?
  let y: Double?
  let width: Double?
  let height: Double?
  let common: SVGCommon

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
    attributes: [Attribute] = []
  ) {
    self.href = href
    self.x = x
    self.y = y
    self.width = width
    self.height = height
    common = SVGCommon(
      element: "Use", typed: ["href", "x", "y", "width", "height"], id: id, class: `class`,
      fill: fill, stroke: stroke, strokeWidth: strokeWidth, strokeLinecap: strokeLinecap,
      strokeLinejoin: strokeLinejoin, dataset: dataset, attributes: attributes)
  }

  public func render(into writer: inout HTMLWriter) {
    writer.startTag("use")
    writer.url("href", href)
    writer.attribute("x", x.map(svgNumber))
    writer.attribute("y", y.map(svgNumber))
    writer.attribute("width", width.map(svgNumber))
    writer.attribute("height", height.map(svgNumber))
    common.render(into: &writer)
    writer.markup("/>")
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
/// (`1.5`, `1e-05`, both in SVG's number grammar). Traps on a value that is not finite: the computation is the bug.
func svgNumber(_ value: Double) -> String {
  precondition(value.isFinite, "SVG number \(value): give a finite number")
  if value == value.rounded() && abs(value) < 1e15 {
    return String(Int64(value))
  }
  return value.description
}
