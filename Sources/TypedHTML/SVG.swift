// Decision 30. Path data and point lists are `String`: grammars of their own.

public protocol SVGContent: Node {}

/// `none` is `noPaint` (decision 26).
public enum Paint: Hashable, Sendable {
  case noPaint
  case currentColor
  case color(String)
  case url(ID)

  var text: String {
    switch self {
    case .noPaint: "none"
    case .currentColor: "currentColor"
    case .color(let color): color
    case .url(let id): "url(#\(cssIdentifier(id.value)))"
    }
  }

  var ids: [ID] {
    if case .url(let id) = self { [id] } else { [] }
  }
}

public enum StrokeLinecap: String, Sendable {
  case butt
  case round
  case square
}

public enum StrokeLinejoin: String, Sendable {
  case miter
  case miterClip = "miter-clip"
  case round
  case bevel
  case arcs
}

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

/// No `.px`: a plain number is one (decision 30).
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

/// `noAlignment` is SVG's `none` (decision 26).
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

public enum SVGAlignment: String, Hashable, Sendable {
  case xMinYMin, xMidYMin, xMaxYMin
  case xMinYMid, xMidYMid, xMaxYMid
  case xMinYMax, xMidYMax, xMaxYMax
}

public enum SVGMeetOrSlice: String, Hashable, Sendable {
  case meet
  case slice
}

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
  let site: CallSite

  /// `typed`: the element's own parameters, each named as its attribute; `leftOut`: a common attribute the element
  /// takes no parameter for, with the fix its trap names (decision 28). `numbers`: each named by its parameter.
  init(
    element: StaticString, typed: Set<String>, leftOut: [String: String] = [:], id: ID?,
    class: [Class], fill: Paint? = nil, stroke: Paint? = nil, strokeWidth: Double? = nil,
    strokeLinecap: StrokeLinecap? = nil, strokeLinejoin: StrokeLinejoin? = nil,
    dataset: [DataAttribute], attributes: [Attribute], aria: Bool = false,
    numbers: [(name: StaticString, value: Double?)] = [], site: CallSite
  ) {
    var fixes = leftOut
    if !attributes.isEmpty {
      for name in typed {
        fixes[name] = "pass it as \(name):"
      }
    }
    checkUntyped(
      attributes, dataset: dataset, element: element, typed: fixes, globals: svgTypedAttributes,
      aria: aria, at: site)
    id?.check(at: site)
    for name in `class` {
      name.check(at: site)
    }
    for paint in [fill, stroke] {
      if case .url(let id) = paint { id.check(at: site) }
    }
    for (name, number) in numbers + [("strokeWidth", strokeWidth)] {
      if let number {
        site.require(number.isFinite, "\(element) \(name) \(number): give a finite number")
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

private let svgTypedAttributes: [String: String] = [
  "id": "pass it as id:", "class": "pass it as class:", "fill": "pass it as fill:",
  "stroke": "pass it as stroke:", "stroke-width": "pass it as strokeWidth:",
  "stroke-linecap": "pass it as strokeLinecap:", "stroke-linejoin": "pass it as strokeLinejoin:",
  "xmlns": "SVG writes it: leave it out",
]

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
        ("width", width?.amount), ("height", height?.amount), ("viewBox minX", viewBox?.minX),
        ("viewBox minY", viewBox?.minY), ("viewBox width", viewBox?.width),
        ("viewBox height", viewBox?.height),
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

  /// Decision 31.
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
        writer.child(child)
      }
      writer.endTag("svg", at: common.site)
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

  /// Decision 31.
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
        writer.child(child)
      }
      writer.endTag("g", at: common.site)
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

private let defsLeftOut: [String: String] = [
  "fill": "Defs draws nothing: give it to the shapes inside",
  "stroke": "Defs draws nothing: give it to the shapes inside",
  "stroke-width": "Defs draws nothing: give it to the shapes inside",
  "stroke-linecap": "Defs draws nothing: give it to the shapes inside",
  "stroke-linejoin": "Defs draws nothing: give it to the shapes inside",
]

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
      element: "Defs", typed: [],
      leftOut: defsLeftOut, id: id, class: `class`, dataset: dataset, attributes: attributes,
      site: site)
    storage = Storage(common: common, children: children)
  }

  public func render(into writer: inout HTMLWriter) {
    storage.render(into: &writer)
  }

  func walk(_ walker: inout PageWalker) {
    storage.walk(&walker)
  }

  /// Decision 31.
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
        writer.child(child)
      }
      writer.endTag("defs", at: common.site)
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

/// Named apart from HTML's `title`, which `Head` writes.
public struct SVGTitle: SVGContent, WalkedNode {
  let text: Words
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
    writer.endTag("title", at: site)
  }

  func walk(_ walker: inout PageWalker) {
    walker.enter("title", ElementAttributes(), at: site)
    walker.text(text.text)
    walker.exit()
  }
}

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

  /// Decision 31.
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
      numbers: [("cx", cx), ("cy", cy), ("r", r)], site: site)
    storage = Storage(cx: cx, cy: cy, r: r, common: common)
  }

  public func render(into writer: inout HTMLWriter) {
    storage.render(into: &writer)
  }

  func walk(_ walker: inout PageWalker) {
    storage.walk(&walker)
  }

  /// Decision 31.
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
      numbers: [("cx", cx), ("cy", cy), ("rx", rx), ("ry", ry)], site: site)
    storage = Storage(cx: cx, cy: cy, rx: rx, ry: ry, common: common)
  }

  public func render(into writer: inout HTMLWriter) {
    storage.render(into: &writer)
  }

  func walk(_ walker: inout PageWalker) {
    storage.walk(&walker)
  }

  /// Decision 31.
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
      numbers: [
        ("x", x), ("y", y), ("width", width), ("height", height), ("rx", rx), ("ry", ry),
      ], site: site)
    storage = Storage(x: x, y: y, width: width, height: height, rx: rx, ry: ry, common: common)
  }

  public func render(into writer: inout HTMLWriter) {
    storage.render(into: &writer)
  }

  func walk(_ walker: inout PageWalker) {
    storage.walk(&walker)
  }

  /// Decision 31.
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

private let lineLeftOut: [String: String] = [
  "fill": "a line has no inside to fill: leave it out",
  "stroke-linejoin": "a line has no joins: leave it out",
]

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
      element: "Line", typed: ["x1", "y1", "x2", "y2"],
      leftOut: lineLeftOut, id: id, class: `class`, stroke: stroke, strokeWidth: strokeWidth,
      strokeLinecap: strokeLinecap, dataset: dataset, attributes: attributes,
      numbers: [
        ("x1", x1?.amount), ("y1", y1?.amount), ("x2", x2?.amount), ("y2", y2?.amount),
      ], site: site)
    storage = Storage(x1: x1, y1: y1, x2: x2, y2: y2, common: common)
  }

  public func render(into writer: inout HTMLWriter) {
    storage.render(into: &writer)
  }

  func walk(_ walker: inout PageWalker) {
    storage.walk(&walker)
  }

  /// Decision 31.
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

  /// Decision 31.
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

  /// Decision 31.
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
      numbers: [("x", x), ("y", y), ("width", width), ("height", height)], site: site)
    storage = Storage(href: href, x: x, y: y, width: width, height: height, common: common)
  }

  public func render(into writer: inout HTMLWriter) {
    storage.render(into: &writer)
  }

  func walk(_ walker: inout PageWalker) {
    storage.walk(&walker)
  }

  /// Decision 31.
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

/// Swift's shortest round-trip form is in SVG's number grammar. The element's init refuses a value not finite at its
/// caller's line (decision 32); this trap is a backstop.
func svgNumber(_ value: Double) -> String {
  precondition(value.isFinite, "SVG number \(value): give a finite number")
  if value == value.rounded() && abs(value) < 1e15 {
    return String(Int64(value))
  }
  return value.description
}
