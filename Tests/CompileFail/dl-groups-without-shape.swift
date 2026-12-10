// error: a DlGroups is .bare([DlGroup(term:detail:)]), or .divs([DlDiv(group:)]) for groups each in a div
import TypedHTML

let list = Dl(groups: [DlGroup(term: Dt(children: ["Name"]), detail: Dd(children: ["Ann"]))])
