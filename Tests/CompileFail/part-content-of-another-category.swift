// error: type 'Wrong' does not conform to protocol 'PhrasingPart'
import TypedHTML

struct Block: FlowPart {
  var content: Text { Text("x") }
}

struct Wrong: PhrasingPart {
  var content: Block { Block() }
}
