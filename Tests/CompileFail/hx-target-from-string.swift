// error: an HxSelector says its kind: .id("list") for "#list", .closest("…"), .find("…"), .css("…") or .this
import TypedHTML

let more = Button(hx: Hx(request: .get("/more"), target: "#list"), children: ["More"])
