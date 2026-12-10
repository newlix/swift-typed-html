// error: Ol takes items: [Li], each Li(children: [...])
import TypedHTML

let steps = Ol(items: [Li(children: ["One"]), P(children: ["Two"])])
