// error: an HxRequest is its verb and URL: .get("/x"), .post("/x"), …
import TypedHTML

let more = Button(hx: Hx(request: "/more"), children: ["More"])
