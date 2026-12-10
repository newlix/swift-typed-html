// error: DlDiv is not flow content: put it in Dl
import TypedHTML

let group = DlGroup(term: Dt(children: [Text("Name")]), detail: Dd(children: [Text("Ann")]))
let box = Div(children: [Text("x"), DlDiv(group: group)])
