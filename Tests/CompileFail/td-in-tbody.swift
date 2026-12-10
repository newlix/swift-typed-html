// error: cannot convert value of type '[Td]' to expected argument type '[Tr]'
import TypedHTML

let body = Tbody(rows: [Td(children: [Text("cell")])])
