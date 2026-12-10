// error: for takes an ID, not a String: pass along the ID the value was made as, or write "\(text)" for a String known to be one token
import TypedHTML

let s = "x"
let label = Label(for: s, children: ["Email"])
