// error: a Class is a literal, as "card": a class chosen at run time is a switch over literals
import TypedHTML

let name = "card"
let box = Div(class: [Class(stringLiteral: name)], children: [])
