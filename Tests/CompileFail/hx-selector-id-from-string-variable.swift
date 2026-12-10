// error: HxSelector.id takes an ID, not a String: pass along the ID the value was made as, or write .id("\(text)") for a String known to be one token
import TypedHTML

func more(list: String) -> Button {
  Button(hx: Hx(request: .get("/more"), target: .id(list)), children: ["More"])
}
