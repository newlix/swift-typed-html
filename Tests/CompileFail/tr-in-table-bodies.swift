// error: TableRows.bodies takes [Tbody]: put the rows in Tbody(rows: [...]), or write .rows([...])
import TypedHTML

let table = Table(rows: .bodies([Tr(cells: [Td(children: ["Ann"])])]))
