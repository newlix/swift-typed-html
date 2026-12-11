/// Decision 30: chosen by hand, as no pinned index lists SVG's elements (`spec/indices.html` leaves `svg` unmapped).
struct SVGElement {
  let typeName: String
  let tag: String
  let placement: SVGPlacement
  var parameters: [SVGParameter] = []
  var renderOrder: [String]?
  let shared: [SVGShared]
  var leftOut: [(attribute: String, fix: String)] = []
  let content: SVGElementContent
  var note: String?
}

enum SVGPlacement {
  case root
  case content(containers: String)
}

enum SVGElementContent {
  case children
  case nothing
  case text
}

struct SVGParameter {
  let label: String
  let type: SVGValue
  var isRequired = false
}

enum SVGValue {
  case number
  case length
  case viewBox
  case preserveAspectRatio
  case text
  case url
}

enum SVGShared: String, CaseIterable {
  case fill, stroke, strokeWidth, strokeLinecap, strokeLinejoin, id, `class`, role, aria, dataset
  case attributes

  static let renderOrder: [SVGShared] = [
    .id, .class, .fill, .stroke, .strokeWidth, .strokeLinecap, .strokeLinejoin, .role, .aria,
    .dataset, .attributes,
  ]
}

let svgNamespace = (
  attribute: "xmlns", value: "http://www.w3.org/2000/svg", fix: "SVG writes it: leave it out"
)

private let drawn: [SVGShared] = SVGShared.allCases.filter { $0 != .role && $0 != .aria }

private let defsDrawsNothing = "Defs draws nothing: give it to the shapes inside"

private let anywhere = "SVG, G or Defs"

let svgElements: [SVGElement] = [
  SVGElement(
    typeName: "SVG", tag: "svg", placement: .root,
    parameters: [
      SVGParameter(label: "viewBox", type: .viewBox),
      SVGParameter(label: "preserveAspectRatio", type: .preserveAspectRatio),
      SVGParameter(label: "width", type: .length), SVGParameter(label: "height", type: .length),
    ],
    renderOrder: ["width", "height", "viewBox", "preserveAspectRatio"],
    shared: SVGShared.allCases, content: .children),
  SVGElement(
    typeName: "G", tag: "g", placement: .content(containers: anywhere), shared: drawn,
    content: .children),
  SVGElement(
    typeName: "Defs", tag: "defs", placement: .content(containers: "SVG or G"),
    shared: [.id, .class, .dataset, .attributes],
    leftOut: ["fill", "stroke", "stroke-width", "stroke-linecap", "stroke-linejoin"].map {
      ($0, defsDrawsNothing)
    }, content: .children),
  SVGElement(
    typeName: "SVGTitle", tag: "title", placement: .content(containers: anywhere), shared: [],
    content: .text, note: "Named apart from HTML's `title`, which `Head` writes."),
  SVGElement(
    typeName: "Path", tag: "path", placement: .content(containers: anywhere),
    parameters: [SVGParameter(label: "d", type: .text, isRequired: true)], shared: drawn,
    content: .nothing),
  SVGElement(
    typeName: "Circle", tag: "circle", placement: .content(containers: anywhere),
    parameters: [
      SVGParameter(label: "cx", type: .number), SVGParameter(label: "cy", type: .number),
      SVGParameter(label: "r", type: .number, isRequired: true),
    ], shared: drawn, content: .nothing),
  SVGElement(
    typeName: "Ellipse", tag: "ellipse", placement: .content(containers: anywhere),
    parameters: [
      SVGParameter(label: "cx", type: .number), SVGParameter(label: "cy", type: .number),
      SVGParameter(label: "rx", type: .number, isRequired: true),
      SVGParameter(label: "ry", type: .number, isRequired: true),
    ], shared: drawn, content: .nothing),
  SVGElement(
    typeName: "Rect", tag: "rect", placement: .content(containers: anywhere),
    parameters: [
      SVGParameter(label: "x", type: .number), SVGParameter(label: "y", type: .number),
      SVGParameter(label: "width", type: .number, isRequired: true),
      SVGParameter(label: "height", type: .number, isRequired: true),
      SVGParameter(label: "rx", type: .number), SVGParameter(label: "ry", type: .number),
    ], shared: drawn, content: .nothing),
  SVGElement(
    typeName: "Line", tag: "line", placement: .content(containers: anywhere),
    parameters: ["x1", "y1", "x2", "y2"].map { SVGParameter(label: $0, type: .length) },
    shared: drawn.filter { $0 != .fill && $0 != .strokeLinejoin },
    leftOut: [
      ("fill", "a line has no inside to fill: leave it out"),
      ("stroke-linejoin", "a line has no joins: leave it out"),
    ], content: .nothing),
  SVGElement(
    typeName: "Polyline", tag: "polyline", placement: .content(containers: anywhere),
    parameters: [SVGParameter(label: "points", type: .text, isRequired: true)], shared: drawn,
    content: .nothing),
  SVGElement(
    typeName: "Polygon", tag: "polygon", placement: .content(containers: anywhere),
    parameters: [SVGParameter(label: "points", type: .text, isRequired: true)], shared: drawn,
    content: .nothing),
  SVGElement(
    typeName: "Use", tag: "use", placement: .content(containers: anywhere),
    parameters: [
      SVGParameter(label: "href", type: .url, isRequired: true),
      SVGParameter(label: "x", type: .number), SVGParameter(label: "y", type: .number),
      SVGParameter(label: "width", type: .number), SVGParameter(label: "height", type: .number),
    ], shared: drawn, content: .nothing),
]
