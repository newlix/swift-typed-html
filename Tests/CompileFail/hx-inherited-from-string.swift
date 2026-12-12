// error: an HxInherited is a case named as Hx's parameter: .select for "hx-select", .swap, .target, …
import TypedHTML

let account = Div(hx: Hx(disinherit: .only(["hx-select"])), children: [])
