// error: cannot convert value of type 'String' to expected argument type 'LanguageTag'
import TypedHTML

let code = "en"
let page = Document(lang: code, head: Head(title: "x"), body: Body())
