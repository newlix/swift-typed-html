// error: an SVGAlignment is a case, as .xMidYMid
import TypedHTML

let icon = SVG(preserveAspectRatio: .align("xMidYMid", .meet), height: .em(1))
