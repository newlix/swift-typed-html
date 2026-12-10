// error: labelledby takes [ID], not [String]: pass along the IDs the values were made as, or write "\(text)" for each String known to be one token
import TypedHTML

let id = "card-title"
let card = Article(aria: ARIA(labelledby: [id]), children: [])
