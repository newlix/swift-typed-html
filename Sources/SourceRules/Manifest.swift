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
  let settingsText = resolved(settings, in: tokens).text
  // A setting under `.when` does not count: the builds it leaves out would only warn.
  let sets =
    settingsText.contains("treatAllWarnings(as:.error)")
    || settingsText.contains("treatWarning(\"DeprecatedDeclaration\",as:.error)")
    || unconditionedFlags(in: settingsText).contains("\"-warnings-as-errors\"")
  // Decision 46: a `.warning` setting anywhere refuses.
  return sets && !settingsText.contains("treatAllWarnings(as:.warning)")
    && !settingsText.contains("treatWarning(\"DeprecatedDeclaration\",as:.warning)")
}

/// The expression's text, then that of each constant it names, in no source order; `unread` when it names a word no
/// `let` or `var` declares (a function, a loop's variable). An argument label and an implicit member are no
/// constant's name; a member named through its type (`Settings.strict`) is.
private func resolved(_ value: ArraySlice<Token>, in tokens: [Token]) -> (
  text: String, unread: Bool
) {
  var pending = [value]
  var read: Set<String> = []
  var text = ""
  var unread = false
  while let next = pending.popLast() {
    for index in next.indices {
      let token = tokens[index]
      text += token.kind == .string ? "\"\(token.text)\"" : token.text
      guard token.kind == .word, index > 1, !isImplicitMember(index, in: tokens),
        !(index + 1 < tokens.count && tokens[index + 1].text == ":"
          && ["(", ","].contains(tokens[index - 1].text)),
        read.insert(token.text).inserted
      else { continue }
      guard
        let declared = tokens.indices.dropFirst().first(where: {
          ["let", "var"].contains(tokens[$0 - 1].text) && tokens[$0].text == token.text
        }),
        let equals = tokens[declared...].firstIndex(where: { $0.text == "=" })
      else {
        unread = true
        continue
      }
      pending.append(expression(tokens, from: equals + 1))
    }
  }
  return (text, unread)
}

private func isImplicitMember(_ index: Int, in tokens: [Token]) -> Bool {
  let before = tokens[index - 2]
  return tokens[index - 1].text == "." && before.kind != .word && ![")", "]"].contains(before.text)
}

private func unconditionedFlags(in settingsText: String) -> String {
  settingsText.split(separator: "unsafeFlags([", omittingEmptySubsequences: false).dropFirst()
    .compactMap { call in
      let flags = call.prefix { $0 != "]" }
      return call.dropFirst(flags.count).hasPrefix("])") ? String(flags) : nil
    }.joined(separator: ",")
}

/// Decision 47.
package struct ManifestTarget: Equatable, Sendable {
  package enum Lint: Equatable, Sendable {
    case applied
    case omitted
    case unread
  }

  package let name: String
  package let line: Int
  package let lint: Lint
}

private let lintPluginText = ".plugin(name:\"TypedHTMLLint\""

/// Each `.target(`, `.executableTarget(` and `.testTarget(` whose `name:` is a literal, in manifest order; the
/// others (`.plugin(`, `.macro(`, `.binaryTarget(`) build no page.
package func manifestTargets(_ manifest: String) -> [ManifestTarget] {
  let tokens = lex(manifest)
  let everyTarget = tokens.indices.dropFirst().dropLast().contains { index in
    tokens[index].text == "plugins" && tokens[index - 1].text == "."
      && tokens[index + 1].text == "=" && coversEveryTarget(assignment: index - 1, in: tokens)
      && resolved(expression(tokens, from: index + 2), in: tokens).text.contains(lintPluginText)
  }
  var found: [ManifestTarget] = []
  for index in tokens.indices.dropFirst().dropLast()
  where ["target", "executableTarget", "testTarget"].contains(tokens[index].text)
    && tokens[index - 1].text == "." && tokens[index + 1].text == "("
    && !isDependency(call: index + 1, in: tokens)
  {
    var name: Token?
    var plugins: ArraySlice<Token>?
    var depth = 0
    for position in (index + 1)..<max(index + 1, tokens.count - 2) {
      let text = tokens[position].text
      if ["(", "[", "{"].contains(text) { depth += 1 }
      if [")", "]", "}"].contains(text) {
        depth -= 1
        if depth == 0 { break }
      }
      guard depth == 1, tokens[position + 1].text == ":",
        ["(", ","].contains(tokens[position - 1].text)
      else { continue }
      if text == "name" && tokens[position + 2].kind == .string { name = tokens[position + 2] }
      if text == "plugins" { plugins = expression(tokens, from: position + 2) }
    }
    guard let name else { continue }
    let lint: ManifestTarget.Lint
    if everyTarget {
      lint = .applied
    } else if let plugins {
      let read = resolved(plugins, in: tokens)
      lint = read.text.contains(lintPluginText) ? .applied : read.unread ? .unread : .omitted
    } else {
      lint = .omitted
    }
    found.append(ManifestTarget(name: name.text, line: name.line, lint: lint))
  }
  return found
}
