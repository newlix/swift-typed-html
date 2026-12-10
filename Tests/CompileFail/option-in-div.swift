// error: Option is not flow content: put it in Select(options:), Datalist(options:) or Optgroup(options:)
import TypedHTML

let box = Div(children: [Option(text: "one")])
