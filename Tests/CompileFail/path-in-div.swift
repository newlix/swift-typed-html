// error: conformance of 'Path' to 'Flow' is unavailable: Path is SVG content: put it in SVG, G or Defs
import TypedHTML

let box = Div(children: [Text("Icon"), Path(d: "M5 12h14")])
