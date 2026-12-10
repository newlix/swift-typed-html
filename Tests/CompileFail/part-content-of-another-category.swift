// error: cannot convert value of type 'Block' to expected element type 'any Phrasing'
import TypedHTML

struct Block: FlowPart {
  var content: [any Flow] { [Div(children: [])] }
}

struct Wrong: PhrasingPart {
  var content: [any Phrasing] { [Block()] }
}
