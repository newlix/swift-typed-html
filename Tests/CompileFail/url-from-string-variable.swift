// error: href takes a URLValue, not a String: write URLValue(text) for a URL made at run time
import TypedHTML

let path = "/docs"
let link = A(href: path, children: ["Docs"])
