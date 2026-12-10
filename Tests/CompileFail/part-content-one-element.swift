// error: type 'Card' does not conform to protocol 'FlowPart'
import TypedHTML

struct Card: FlowPart {
  var content: Div { Div(children: ["card"]) }
}
