import TypedHTML

// A node of the site's own, and a class literal the first render would trap on: both refused by the build.
struct Badge: Phrasing {
  func render(into writer: inout HTMLWriter) {}
}

func badges() -> P {
  P(class: ["badge wide"], children: [Badge()])
}

// An id, a data attribute's name and an attribute's name the first render would trap on.
func tags() -> Div {
  Div(
    id: "two words",
    dataset: [DataAttribute(name: "Wide", value: "x")],
    attributes: [Attribute(name: "title", value: "x")],
    children: [])
}
