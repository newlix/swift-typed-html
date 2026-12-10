// error: Tbody takes rows: [Tr], each Tr(cells: [...])
import TypedHTML

let body = Tbody(rows: [Td(children: ["cell"])])
