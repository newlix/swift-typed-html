// error: TableRows.rows takes [Tr]: put the cells in Tr(cells: [...])
import TypedHTML

let table = Table(rows: .rows([Td(children: ["Ann"])]))
