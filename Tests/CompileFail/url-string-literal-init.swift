// error: a URLValue made at run time is URLValue(text)
import TypedHTML

let path = "/docs"
let link = A(href: URLValue(stringLiteral: path), children: ["Docs"])
