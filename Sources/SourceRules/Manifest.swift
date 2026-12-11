/// Decision 46.
package enum WarningsAsErrors: Equatable, Sendable {
  case set
  case refused(line: Int, text: String)
  case unread
}

package func warningsAsErrors(manifest: String, target: String) -> WarningsAsErrors {
  let tokens = lex(manifest)
  for index in tokens.indices.dropFirst().dropLast()
  where tokens[index].text == "swiftSettings" && tokens[index - 1].text == "."
    && tokens[index + 1].text == "=" && coversEveryTarget(assignment: index - 1, in: tokens)
  {
    if setsWarningsAsErrors(expression(tokens, from: index + 2), in: tokens) { return .set }
  }
  guard
    let nameIndex = tokens.indices.dropFirst(2).dropLast(2).first(where: {
      tokens[$0].text == "name" && tokens[$0 - 1].text == "(" && tokens[$0 + 1].text == ":"
        && tokens[$0 - 2].text.hasSuffix("arget")
        && tokens[$0 + 2].kind == .string && tokens[$0 + 2].text == target
        && !isDependency(call: $0 - 1, in: tokens)
    })
  else { return .unread }
  var depth = 0
  var index = nameIndex
  while index < tokens.count - 1 {
    let text = tokens[index].text
    if ["(", "[", "{"].contains(text) { depth += 1 }
    if [")", "]", "}"].contains(text) {
      depth -= 1
      if depth < 0 { break }
    }
    if depth == 0 && text == "swiftSettings" && tokens[index + 1].text == ":" {
      if setsWarningsAsErrors(expression(tokens, from: index + 2), in: tokens) { return .set }
      break
    }
    index += 1
  }
  return .refused(
    line: tokens[nameIndex].line,
    text:
      "target \(target) must build with warnings as errors (swiftSettings: [.treatAllWarnings(as: .error)]): a Words in a String interpolation is refused only as a warning"
  )
}

/// A loop with a `where` or a condition before the assignment sets some targets: it is not read as setting this one.
private func coversEveryTarget(assignment dot: Int, in tokens: [Token]) -> Bool {
  guard dot >= 8, tokens[dot - 2].text == "{" else { return false }
  let head = tokens[(dot - 8)..<(dot - 2)].map(\.text)
  return head == ["for", tokens[dot - 1].text, "in", "package", ".", "targets"]
}

private func isDependency(call open: Int, in tokens: [Token]) -> Bool {
  var depth = 0
  for index in tokens.indices[..<open].reversed() {
    let text = tokens[index].text
    if [")", "]", "}"].contains(text) { depth += 1 }
    if ["(", "[", "{"].contains(text) {
      if depth > 0 {
        depth -= 1
        continue
      }
      return text == "[" && index >= 2 && tokens[index - 1].text == ":"
        && tokens[index - 2].text == "dependencies"
    }
  }
  return false
}

private func expression(_ tokens: [Token], from start: Int) -> ArraySlice<Token> {
  var depth = 0
  var end = start
  while end < tokens.count {
    let text = tokens[end].text
    if depth == 0 && (text == "," || (end > start && statementKeywords.contains(text))) { break }
    if ["(", "[", "{"].contains(text) { depth += 1 }
    if [")", "]", "}"].contains(text) {
      depth -= 1
      if depth < 0 { break }
    }
    end += 1
  }
  return tokens[start..<end]
}

private let statementKeywords: Set<String> = ["let", "var", "func", "for", "if", "import"]

private func setsWarningsAsErrors(_ settings: ArraySlice<Token>, in tokens: [Token]) -> Bool {
  var pending = [settings]
  var read: Set<String> = []
  var settingsText = ""
  while let next = pending.popLast() {
    for token in next {
      settingsText += token.kind == .string ? "\"\(token.text)\"" : token.text
      guard token.kind == .word, read.insert(token.text).inserted,
        let declared = tokens.indices.dropFirst().first(where: {
          ["let", "var"].contains(tokens[$0 - 1].text) && tokens[$0].text == token.text
        }),
        let equals = tokens[declared...].firstIndex(where: { $0.text == "=" })
      else { continue }
      pending.append(expression(tokens, from: equals + 1))
    }
  }
  // A setting under `.when` does not count: the builds it leaves out would only warn.
  let sets =
    settingsText.contains("treatAllWarnings(as:.error)")
    || settingsText.contains("treatWarning(\"DeprecatedDeclaration\",as:.error)")
    || unconditionedFlags(in: settingsText).contains("\"-warnings-as-errors\"")
  // A `.warning` setting anywhere refuses: the constants read above are joined in no source order, so which of two
  // settings comes last cannot be told.
  return sets && !settingsText.contains("treatAllWarnings(as:.warning)")
    && !settingsText.contains("treatWarning(\"DeprecatedDeclaration\",as:.warning)")
}

private func unconditionedFlags(in settingsText: String) -> String {
  settingsText.split(separator: "unsafeFlags([", omittingEmptySubsequences: false).dropFirst()
    .compactMap { call in
      let flags = call.prefix { $0 != "]" }
      return call.dropFirst(flags.count).hasPrefix("])") ? String(flags) : nil
    }.joined(separator: ",")
}
