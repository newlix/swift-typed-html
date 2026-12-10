import SourceRules

// Decisions 35 and 37.

/// `open` is refused only as a call, `open(`, as it is also an access modifier.
let impureNames: [String: String] = [
  "Date": "a clock",
  "ContinuousClock": "a clock",
  "SuspendingClock": "a clock",
  "DispatchTime": "a clock",
  "clock_gettime": "a clock",
  "gettimeofday": "a clock",
  "mach_absolute_time": "a clock",
  "random": "randomness",
  "randomElement": "randomness",
  "shuffled": "randomness",
  "shuffle": "randomness",
  "SystemRandomNumberGenerator": "randomness",
  "arc4random": "randomness",
  "arc4random_uniform": "randomness",
  "UUID": "randomness",
  "FileManager": "the file system",
  "FileHandle": "the file system",
  "fopen": "the file system",
  "open": "the file system",
  "URLSession": "the network",
  "ProcessInfo": "the environment",
  "getenv": "the environment",
  "setenv": "the environment",
]

struct Finding: Equatable, CustomStringConvertible {
  let line: Int
  let problem: String
  let fix: String

  var description: String {
    "\(line): \(problem): \(fix)"
  }
}

func sourceFindings(_ source: String) -> [Finding] {
  let tokens = lex(source)
  var findings: [Finding] = []
  var scopes: [Scope] = [.file]
  var pendingType: Scope?
  for (index, token) in tokens.enumerated() where token.kind != .string {
    let next = index + 1 < tokens.count ? tokens[index + 1] : nil
    switch token.text {
    case "{":
      scopes.append(pendingType ?? .block)
      pendingType = nil
    case "}":
      if scopes.count > 1 { scopes.removeLast() }
    case "struct", "enum", "class", "actor", "extension", "protocol":
      guard let next, next.kind == .word, !declarationKeywords.contains(next.text) else { break }
      pendingType = .type(name: next.text, isNoncopyable: false)
      let modifiers = modifiersBefore(index, in: tokens)
      if ["class", "actor"].contains(token.text)
        && (modifiers.contains("public") || modifiers.contains("open"))
      {
        findings.append(
          Finding(
            line: token.line, problem: "public \(token.text) \(next.text)",
            fix:
              "every public type is a struct or an enum: make it a struct, holding a class of lets inside if it needs one reference (decision 31)"
          ))
      }
    case "Copyable":
      if index > 0, tokens[index - 1].text == "~", case .type(let name, _) = pendingType {
        pendingType = .type(name: name, isNoncopyable: true)
      }
    case "var":
      if let finding = storedVar(at: index, in: tokens, scope: scopes[scopes.count - 1]) {
        findings.append(finding)
      }
    case "@unchecked":
      findings.append(
        Finding(
          line: token.line, problem: "@unchecked Sendable",
          fix: "hold only Sendable lets, so the compiler checks the conformance"))
    case "nonisolated"
    where next?.text == "(" && index + 2 < tokens.count && tokens[index + 2].text == "unsafe":
      findings.append(
        Finding(
          line: token.line, problem: "nonisolated(unsafe)",
          fix: "make the value a let of a Sendable type, which needs no exemption"))
    case "none"
    where [",", ")"].contains(next?.text ?? "") && index >= 3
      && tokens[index - 1].text.hasSuffix(".")
      && (tokens[index - 2].text == "=" || tokens[index - 3].text == "="):
      findings.append(
        Finding(
          line: token.line, problem: "a parameter defaulted to .none",
          fix:
            "write = nil: a .none default is a value each debug frame of each call keeps a slot for (decision 37)"
        ))
    case "import" where index == 0 || tokens[index - 1].text != ".":
      findings.append(
        Finding(
          line: token.line, problem: "import \(next?.text ?? "")",
          fix: "the library uses the standard library alone (decision 13)"))
    default:
      guard token.kind == .word, let what = impureNames[token.text],
        token.text != "open" || next?.text == "("
      else { break }
      findings.append(
        Finding(
          line: token.line, problem: "\(token.text) reaches \(what)",
          fix:
            "a render and a check depend on the node alone: take the value as a parameter from the site"
        ))
    }
  }
  return findings
}

enum Scope: Equatable {
  case file
  case type(name: String, isNoncopyable: Bool)
  case block
}

/// Words after `class` and the like that make it a modifier (`class func`), not a type's declaration.
private let declarationKeywords: Set<String> = [
  "func", "var", "let", "subscript", "init", "deinit", "typealias", "case", "static", "final",
]

private let modifierWords: Set<String> = [
  "public", "open", "package", "internal", "fileprivate", "private", "set", "static", "class",
  "final",
  "override", "lazy", "weak", "unowned", "nonisolated", "unsafe", "mutating", "nonmutating",
  "dynamic",
  "(", ")",
]

private func modifiersBefore(_ index: Int, in tokens: [Token]) -> Set<String> {
  var words: Set<String> = []
  var position = index - 1
  while position >= 0,
    modifierWords.contains(tokens[position].text) || tokens[position].text.hasPrefix("@")
  {
    words.insert(tokens[position].text)
    position -= 1
  }
  return words
}

/// A noncopyable struct's instance `var` passes: its one owner is the only one to see it change.
private func storedVar(at index: Int, in tokens: [Token], scope: Scope) -> Finding? {
  if scope == .block { return nil }
  let modifiers = modifiersBefore(index, in: tokens)
  let isStatic = modifiers.contains("static") || modifiers.contains("class")
  if !isStatic, case .type(_, isNoncopyable: true) = scope { return nil }
  guard isStored(after: index, in: tokens) else { return nil }
  let name = index + 1 < tokens.count ? tokens[index + 1].text : ""
  let line = tokens[index].line
  switch scope {
  case .file:
    return Finding(
      line: line, problem: "var \(name) at file scope, a global that changes",
      fix: "make it a let, or pass the value where it is needed")
  case .type(let type, _) where isStatic:
    return Finding(
      line: line, problem: "static var \(name) in \(type), state every caller shares",
      fix: "make it a static let, or a computed static var")
  case .type(let type, _):
    return Finding(
      line: line, problem: "stored var \(name) in \(type)",
      fix:
        "stored properties are let: build a new value instead, or make \(type) a ~Copyable struct if it gathers what one owner writes"
    )
  case .block:
    return nil
  }
}

private func isStored(after index: Int, in tokens: [Token]) -> Bool {
  var depth = 0
  var previousLine = tokens[index].line
  for position in (index + 1)..<tokens.count {
    let token = tokens[position]
    if depth == 0 && token.kind != .string {
      if token.line > previousLine && !["{", "=", ".", "->", "&"].contains(token.text) {
        return true
      }
      switch token.text {
      case "=", ";", "}": return true
      case "{":
        let first = position + 1 < tokens.count ? tokens[position + 1].text : ""
        return first == "willSet" || first == "didSet"
      default: break
      }
    }
    switch token.text {
    case "(", "[": depth += 1
    case ")", "]": depth -= 1
    default: break
    }
    previousLine = token.line
  }
  return true
}
