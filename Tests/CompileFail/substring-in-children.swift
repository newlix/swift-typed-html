// error: a Substring is no text: write String(substring)
import TypedHTML

let line = "a: b"
let label = P(children: [line.dropFirst(3)])
