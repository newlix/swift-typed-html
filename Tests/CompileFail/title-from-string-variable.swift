// error: title takes Words, not a String: pass along the Words the text was made as, or write "\(text)" for a String known never to be empty
import TypedHTML

let name = "Settings"
let box = Section(title: name, children: [])
