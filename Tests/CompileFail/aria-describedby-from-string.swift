// error: describedby takes [ID], not [String]: pass along the IDs the values were made as, or write "\(text)" for each String known to be one token
import TypedHTML

let help = "email-help"
let field = Input(type: .email, aria: ARIA(describedby: [help]))
