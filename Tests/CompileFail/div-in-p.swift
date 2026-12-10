// error: 'init(id:class:hidden:lang:title:tabindex:dir:children:)' is unavailable: P takes Phrasing children: put a Flow element beside the P, or use SpanElement
import TypedHTML

let page = P(children: [Text("Hello"), Div(children: [Text("block")])])
