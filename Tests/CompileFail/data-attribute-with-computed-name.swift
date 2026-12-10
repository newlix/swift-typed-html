// error: a data attribute's name is a literal (a StaticString): write it in the call, or make the value a type of the kit's own that names it
import TypedHTML

let key = "plan"
let card = Div(dataset: [DataAttribute(name: key, value: "pro")], children: [])
