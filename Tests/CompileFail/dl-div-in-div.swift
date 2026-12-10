// error: DlDiv is not flow content: put it in Dl
import TypedHTML

let group = DlGroup(term: Dt(children: ["Name"]), detail: Dd(children: ["Ann"]))
let box = Div(children: ["x", DlDiv(group: group)])
