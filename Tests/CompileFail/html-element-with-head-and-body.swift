// error: the html element is Document(lang:head:body:), which writes it
import TypedHTML

let page = Html(lang: "en", head: Head(title: "Home"), body: Body(children: []))
