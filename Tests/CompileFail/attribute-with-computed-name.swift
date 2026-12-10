// error: an attribute's name is a literal (a StaticString): write it in the call, as Attribute(name: "hx-swap-oob", value: …)
import TypedHTML

let name = "hx-swap-oob"
let row = Div(attributes: [Attribute(name: name, value: "true")], children: [])
