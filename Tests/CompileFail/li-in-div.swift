// error: Li is not flow content: put it in Ol(items:), Ul(items:) or Menu(items:)
import TypedHTML

let box = Div(children: ["Steps", Li(children: ["one"])])
