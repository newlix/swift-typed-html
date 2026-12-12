// error: a CSSSelector is a literal: write "\(text)" for a selector made at run time
import TypedHTML

let rows = "tr"
let hx = Hx(select: CSSSelector(stringLiteral: rows))
