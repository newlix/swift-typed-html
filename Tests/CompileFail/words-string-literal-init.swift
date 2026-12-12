// error: Words are a literal: write "\(text)" for a String known never to be empty
import TypedHTML

let label = "Close"
let aria = ARIA(label: Words(stringLiteral: label))
