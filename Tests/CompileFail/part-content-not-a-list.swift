// error: cannot convert return expression of type 'Div' to return type '[any Flow]'
import TypedHTML

struct Card: FlowPart {
  var content: [any Flow] { Div(children: ["card"]) }
}
