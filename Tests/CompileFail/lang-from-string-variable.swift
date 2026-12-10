// error: lang takes a LanguageTag, not a String: write it as a literal, as "en", or "\(text)" for a String known to be a language tag
import TypedHTML

let code = "en"
let page = Document(lang: code, head: Head(title: "x"), body: Body())
