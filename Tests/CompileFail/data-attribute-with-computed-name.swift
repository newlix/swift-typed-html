// error: cannot convert value of type 'String' to expected argument type 'StaticString'
import TypedHTML

let key = "plan"
let card = Div(dataset: [DataAttribute(name: key, value: "pro")], children: [])
