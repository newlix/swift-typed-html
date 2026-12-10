// error: value of optional type 'URLValue?' must be unwrapped to a value of type 'URLValue'
import TypedHTML

let bundle: URLValue? = "/app.js"
let app = Script(src: bundle)
