// error: a LanguageTag is a literal: write "\(text)" for a String known to be a language tag
import TypedHTML

let code = "en"
let page = Document(lang: LanguageTag(stringLiteral: code), head: Head(title: "x"), body: Body())
