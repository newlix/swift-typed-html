// error: conformance of 'Li' to 'Flow' is unavailable: Li is not flow content: put it in Ol, Ul or Menu
import TypedHTML

let box = Div(children: [Text("Steps"), Li(children: [Text("one")])])
