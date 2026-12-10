# TypedHTML

Agents write TypedHTML entirely; it is fully optimized for agent vibe coding, debugging, and RSI (recursive
self-improvement).

TypedHTML writes HTML from Swift values, typed so that markup the HTML specification refuses does not compile:
a `div` inside a `p`, a string where an enumerated attribute's value belongs, a reference to an id spelled apart from
the id. It needs Swift 6.2 and the standard library alone, on macOS and Linux.

```swift
import TypedHTML

let email: ID = "email"

let form = Form(
  action: "/subscribe", method: .post,
  children: [
    P(children: [
      Label(for: email, children: [Text("Email")]),
      Input(name: "email", required: true, type: .email, id: email),
    ]),
    P(children: [
      Text("Read the "), A(href: "/privacy", children: [Text("privacy note")]), Text(" first."),
    ]),
    Button(type: .submit, children: [Text("Subscribe")]),
  ])

let html = form.render()
```

`html` is `<form action="/subscribe" method="post"><p><label for="email">Email</label><input name="email" required
type="email" id="email"></p>…</form>`, on one line. A `Div` in the `P` does not compile, and the compiler says why: "P
takes Phrasing children: put a Flow element beside the P, or use SpanElement". The elements whose children are fixed
kinds (lists, tables, `select`, `html`) are not generated yet (`DESIGN.md`, "Built so far").

`DESIGN.md` holds the decisions and their reasons.
