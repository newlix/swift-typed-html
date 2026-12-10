// error: an HxParams is .all for "*", .noParams, .only([…]) or .not([…])
import TypedHTML

let hx = Hx(request: .get("/more"), params: "*")
