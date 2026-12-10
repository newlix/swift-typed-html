// error: width takes an SVGLength, not a Double: write .number(x), .em(x) or .percent(x)
import TypedHTML

let size = 1.5
let icon = SVG(width: size, height: .em(1))
