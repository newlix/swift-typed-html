// error: x2 takes an SVGLength, not a Double: write .number(x), .em(x) or .percent(x)
import TypedHTML

let end = 100.0
let line = Line(x1: .number(0), x2: end)
