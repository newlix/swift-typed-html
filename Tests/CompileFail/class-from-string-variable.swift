// error: class takes [Class], not [String]: write each class as a literal, as ["card"]; a class chosen at run time is a switch over literals
import TypedHTML

let name = "card"
let box = Div(class: [name], children: [])
