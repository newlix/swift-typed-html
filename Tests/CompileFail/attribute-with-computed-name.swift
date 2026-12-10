// error: cannot convert value of type 'String' to expected argument type 'StaticString'
import TypedHTML

let name = "hx-swap-oob"
let row = Div(attributes: [Attribute(name: name, value: "true")], children: [])
