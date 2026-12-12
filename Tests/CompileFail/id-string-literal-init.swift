// error: an ID is a literal: write "\(text)" for a String known to be one token
import TypedHTML

let s = "x"
let field = Input(id: ID(stringLiteral: s))
