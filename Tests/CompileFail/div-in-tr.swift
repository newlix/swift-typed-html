// error: Tr takes cells: [any TableCell], each Td(children: [...]), or Th(children: [...]) for a header
import TypedHTML

let row = Tr(cells: [Td(children: ["Ann"]), Div(children: ["42"])])
