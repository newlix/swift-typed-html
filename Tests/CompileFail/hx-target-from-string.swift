// error: cannot convert value of type 'String' to expected argument type 'HxSelector'
import TypedHTML

let more = Button(hx: Hx(request: .get("/more"), target: "#list"), children: [Text("More")])
