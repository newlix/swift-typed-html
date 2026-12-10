// error: an HxPushURL is .true, .false or .url("…")
import TypedHTML

let hx = Hx(request: .get("/more"), pushURL: "true")
