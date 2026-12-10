// error: Thead takes rows: [Tr], each Tr(cells: [...])
import TypedHTML

let head = Thead(rows: [Th(scope: .col, children: ["Name"])])
