// error: an HxDisinherit is .all for "*" or .only([.select, .swap]) for the attributes named
import TypedHTML

let account = Div(hx: Hx(disinherit: [.select, .swap]), children: [])
