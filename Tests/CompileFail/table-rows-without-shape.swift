// error: a TableRows is .rows([Tr(cells: [...])]), or .bodies([Tbody(rows: [...])]) for row groups
import TypedHTML

let table = Table(rows: [Tr(cells: [Td(children: ["Ann"])])])
