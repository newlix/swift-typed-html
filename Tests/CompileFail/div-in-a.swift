// error: 'init(href:target:download:ping:rel:hreflang:type:referrerpolicy:id:class:hidden:lang:title:tabindex:dir:children:)' is unavailable: A takes Phrasing children: put a Flow element beside the A, or use ABlock
import TypedHTML

let link = A(href: "/", children: [Div(children: [Text("home")])])
