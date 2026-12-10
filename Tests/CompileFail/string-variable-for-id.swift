// error: cannot convert value of type 'String' to expected argument type 'ID'
import TypedHTML

let s = "x"
let label = Label(for: s, children: [Text("Email")])
