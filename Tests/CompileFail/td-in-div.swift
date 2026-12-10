// error: conformance of 'Td' to 'Flow' is unavailable: Td is not flow content: put it in Tr
import TypedHTML

let box = Div(children: [Td(children: [Text("cell")])])
