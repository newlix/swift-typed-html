// error: cannot convert value of type 'Dd' to expected argument type 'Dt'
import TypedHTML

let list = Dl(
  groups: .bare([
    DlGroup(term: Dd(children: [Text("Ann")]), detail: Dd(children: [Text("Bob")]))
  ]))
