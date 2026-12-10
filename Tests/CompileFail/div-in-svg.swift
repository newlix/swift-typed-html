// error: cannot convert value of type 'Div' to expected element type 'Array<any SVGContent>.ArrayLiteralElement' (aka 'any SVGContent')
import TypedHTML

let icon = SVG(
  viewBox: ViewBox(minX: 0, minY: 0, width: 24, height: 24), children: [Div(children: [])])
