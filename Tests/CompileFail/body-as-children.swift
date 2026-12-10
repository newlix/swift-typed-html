// error: Document takes body: Body(children: [...])
import TypedHTML

let page = Document(lang: "en", head: Head(title: "Home"), body: [Main(children: [])])
