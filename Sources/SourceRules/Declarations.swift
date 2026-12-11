// The type declarations of a file, which the part finder and the consumer rules read alike.

/// The keywords that declare a type, an extension of one, or a protocol.
let typeKeywords: Set<String> = ["struct", "enum", "class", "actor", "extension", "protocol"]

/// One declaration, at its keyword's line. `name` is as written (`Kit.Badge` for an extension); `inherited` is its
/// inheritance clause, after the name and its generic parameters and before `where` or `{`, each type as written
/// (`Sendable`, `TypedHTML.Flow`), its attributes and generic arguments left out.
struct Declaration {
  let keyword: String
  let name: String
  let line: Int
  let inherited: [String]

  /// The name a call writes: the last of a dotted one.
  var callName: String {
    String(name.split(separator: ".").last ?? Substring(name))
  }
}

/// A keyword followed by a name, its generic parameters, then `:`, `where` or `{`: so `class func`, a member
/// `.class` and a label `class:` declare nothing.
func declarations(in tokens: [Token]) -> [Declaration] {
  var found: [Declaration] = []
  for (index, keyword) in tokens.enumerated()
  where keyword.kind == .word && typeKeywords.contains(keyword.text)
    && (index == 0 || tokens[index - 1].text != ".")
  {
    var position = index + 1
    guard position < tokens.count, tokens[position].kind == .word else { continue }
    var name = tokens[position].text
    position += 1
    while position + 1 < tokens.count, tokens[position].text == ".",
      tokens[position + 1].kind == .word
    {
      name += "." + tokens[position + 1].text
      position += 2
    }
    position = afterAngles(from: position, in: tokens)
    guard position < tokens.count, [":", "where", "{"].contains(tokens[position].text) else {
      continue
    }
    var inherited: [String] = []
    if tokens[position].text == ":" {
      position += 1
      while position < tokens.count, !["{", "where"].contains(tokens[position].text) {
        let token = tokens[position]
        if token.text == ".", position + 1 < tokens.count, tokens[position + 1].kind == .word,
          !inherited.isEmpty
        {
          inherited[inherited.count - 1] += "." + tokens[position + 1].text
          position += 2
          continue
        }
        if token.kind == .word, !token.text.hasPrefix("@") {
          inherited.append(token.text)
        }
        position = afterAngles(from: position + 1, in: tokens)
      }
    }
    found.append(
      Declaration(keyword: keyword.text, name: name, line: keyword.line, inherited: inherited))
  }
  return found
}

/// The name of TypedHTML's that `written`, an inherited type or a callee, names: itself written bare, unless the
/// site declares a type of that name (`declared`), or the part after `TypedHTML.`.
func typedHTMLName(_ written: String, declared: Set<String>) -> String? {
  let parts = written.split(separator: ".")
  if parts.count == 1 { return declared.contains(written) ? nil : written }
  return parts.count == 2 && parts[0] == "TypedHTML" ? String(parts[1]) : nil
}

/// The position after a `<…>` starting at `position` (the lexer joins `>>` into one symbol), or `position` itself
/// where none starts.
func afterAngles(from position: Int, in tokens: [Token]) -> Int {
  guard position < tokens.count, tokens[position].kind == .symbol,
    tokens[position].text.hasPrefix("<")
  else { return position }
  var depth = 0
  var current = position
  while current < tokens.count {
    let token = tokens[current]
    if token.kind == .symbol {
      depth += token.text.filter { $0 == "<" }.count - token.text.filter { $0 == ">" }.count
    }
    current += 1
    if depth <= 0 { break }
  }
  return current
}
