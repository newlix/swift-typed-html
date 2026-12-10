// error: Table requires rows: .rows([Tr(cells: [...])]), or .bodies([Tbody(rows: [...])])
import TypedHTML

let table = Table(caption: Caption(children: ["Totals"]))
