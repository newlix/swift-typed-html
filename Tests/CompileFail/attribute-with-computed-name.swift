// error: an attribute's name is a literal (a StaticString): write it in the call, as Attribute(name: "hx-ext", value: …)
import TypedHTML

let name = "hx-ext"
let row = Div(attributes: [Attribute(name: name, value: "sse")], children: [])
