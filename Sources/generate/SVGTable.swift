/// Decision 30: SVG's elements, chosen by hand, as no pinned index lists them (`spec/indices.html` leaves `svg`
/// unmapped). `SVGEmitter` writes each as `Emitter` writes HTML's; the value types they take (`Paint`, `ViewBox`,
/// `SVGLength`, …) are hand-written in Sources/TypedHTML/SVG.swift beside their text and checks.
struct SVGElement {
  let typeName: String
  let tag: String
  let placement: SVGPlacement
  /// An element's own parameters in label order, each label the SVG attribute it writes.
  var parameters: [SVGParameter] = []
  /// The labels of `parameters` in the order the element writes them, where it is not label order.
  var renderOrder: [String]?
  /// The shared parameters it takes; each element takes `dataset` and `attributes` both or neither.
  let shared: [SVGShared]
  /// Each shared attribute it takes no parameter for, with the fix `attributes:`' trap names (decision 28).
  var leftOut: [(attribute: String, fix: String)] = []
  let content: SVGElementContent
  var note: String?
}

enum SVGPlacement {
  /// `Phrasing`, written with `xmlns`: the `svg` element HTML holds.
  case root
  /// `SVGContent`, its unavailable `Flow` conformance naming the elements whose children take it.
  case content(containers: String)
}

enum SVGElementContent {
  /// `children: [any SVGContent]`.
  case children
  /// A shape, written `<tag …/>`.
  case nothing
  /// `text: Words`.
  case text
}

struct SVGParameter {
  let label: String
  let type: SVGValue
  var isRequired = false
}

/// The type of an element's own parameter. A type the table needs and this lacks is a case added here with its
/// spelling, write, check and refusal, so the generator never meets a type it cannot emit.
enum SVGValue {
  /// A `Double` in SVG's number grammar; one not finite traps.
  case number
  case length
  case viewBox
  case preserveAspectRatio
  /// A `String` in a grammar of its own (path data, a point list), written as given.
  case text
  case url
}

/// The parameters several elements share, in label order.
enum SVGShared: String, CaseIterable {
  case fill, stroke, strokeWidth, strokeLinecap, strokeLinejoin, id, `class`, role, aria, dataset
  case attributes

  /// The order an element writes them in, after its own.
  static let renderOrder: [SVGShared] = [
    .id, .class, .fill, .stroke, .strokeWidth, .strokeLinecap, .strokeLinejoin, .role, .aria,
    .dataset, .attributes,
  ]
}

/// `xmlns`, which the root writes and `attributes:` refuses on every element.
let svgNamespace = (
  attribute: "xmlns", value: "http://www.w3.org/2000/svg", fix: "SVG writes it: leave it out"
)

/// What a drawn element takes: every shared parameter but ARIA's.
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
