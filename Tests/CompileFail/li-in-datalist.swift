// error: Datalist takes options: [Option], each Option(text: "…")
import TypedHTML

let sizes = Datalist(id: "sizes", options: [Li(children: ["S"])])
