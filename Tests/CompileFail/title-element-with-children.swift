// error: Head writes the page's title: give it as Head(title: "…")
import TypedHTML

let head = Head(title: "Home", children: [Title(children: ["Again"])])
