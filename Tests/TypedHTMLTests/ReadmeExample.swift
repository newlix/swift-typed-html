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
