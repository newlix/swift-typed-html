// error: a FormName is a literal: write "\(text)", or FormName(id) for the name an ID spells
import TypedHTML

let name = "email"
let input = Input(name: FormName(stringLiteral: name))
