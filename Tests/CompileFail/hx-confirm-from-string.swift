// error: confirm takes Words, not a String: pass along the Words the text was made as, or write "\(text)" for a String known never to be empty
import TypedHTML

let question = "Delete it?"
let hx = Hx(request: .delete("/jobs/1"), confirm: question)
