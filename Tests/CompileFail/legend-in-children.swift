// error: Legend is not flow content: put it in Fieldset(legend:)
import TypedHTML

let group = Fieldset(children: [Legend(children: ["Plan"]), Input(type: .radio)])
