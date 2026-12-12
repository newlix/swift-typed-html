// error: an HxSwapOOB is .replace for "true", .byID(.beforeend) for a style, or .bySelector(.beforeend, "…") for a style and a selector
import TypedHTML

let alerts = Div(id: "alerts", hx: Hx(swapOOB: "true"), children: [])
