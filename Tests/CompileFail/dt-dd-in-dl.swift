// error: a Dl's group is DlGroup(term: Dt(…), detail: Dd(…)): put each term and its details in one
import TypedHTML

let list = Dl(groups: .bare([Dt(children: ["Name"]), Dd(children: ["Ann"])]))
