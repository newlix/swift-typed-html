// Here, not in typedhtml-lint, so that a test holds its refusals.

package enum LintUsageError: Error, Equatable, CustomStringConvertible {
  case commandLine(String)
  case usage(String?)
  case configLine(place: String, String)

  package var description: String {
    switch self {
    case .commandLine(let message): "typedhtml-lint: \(message)"
    case .usage(let message): (message.map { "typedhtml-lint: \($0)\n" } ?? "") + usageLine
    case .configLine(let place, let message): "\(place): error: \(message)"
    }
  }
}

/// No option names the part to show or a file to leave out: `examplePlace` finds the one and the config holds the
/// other, so each is given in one place.
package struct LintArguments: Sendable {
  package let paths: [String]
  package let printsCounts: Bool
  package let partsFrom: [String]
  package let target: (name: String, manifestPath: String)?

  package init(_ arguments: [String]) throws(LintUsageError) {
    var paths: [String] = []
    var printsCounts = false
    var partsFrom: [String] = []
    var manifest: String?
    var target: String?
    var remaining = arguments[...]
    while let argument = remaining.popFirst() {
      if argument == "--counts" {
        printsCounts = true
        continue
      }
      guard argument.hasPrefix("-") else {
        paths.append(argument)
        continue
      }
      guard let takes = optionValues[argument] else {
        throw .usage("unknown option \(argument)")
      }
      guard let value = remaining.popFirst(), !value.hasPrefix("-") else {
        throw .commandLine("\(argument) takes \(takes)")
      }
      switch argument {
      case "--parts-from": partsFrom.append(value)
      case "--manifest": manifest = value
      default: target = value
      }
    }
    guard !paths.isEmpty else { throw .usage(nil) }
    switch (target, manifest) {
    case (let name?, let manifest?): self.target = (name, manifest)
    case (nil, nil): self.target = nil
    default: throw .commandLine("--manifest and --target go together: give both")
    }
    self.paths = paths
    self.printsCounts = printsCounts
    self.partsFrom = partsFrom
  }
}

private let optionValues = [
  "--parts-from": "the path of a file or folder whose parts and type names count",
  "--manifest": "the path of the package's Package.swift",
  "--target": "the name of the target the files are",
]

let usageLine =
  "usage: typedhtml-lint [--counts] [--parts-from <path>]... [--manifest <path> --target <name>] <path>..."

package struct LintResult: Equatable, Sendable {
  package let output: [String]
  package let findings: [String]
}

package func configPath(manifest: String) -> String {
  guard let slash = manifest.lastIndex(of: "/") else { return "typedhtml-lint.txt" }
  return manifest[...slash] + "typedhtml-lint.txt"
}

package struct LintConfig: Equatable, Sendable {
  package enum PathKind: Sendable {
    case file
    case folder
    case missing
  }

  package let excluded: [String: String]

  package static let empty = LintConfig(excluded: [:])

  init(excluded: [String: String]) {
    self.excluded = excluded
  }

  package init(_ text: String, file: String, pathKind: (String) -> PathKind) throws(LintUsageError)
  {
    let folder = file.lastIndex(of: "/").map { String(file[...$0]) } ?? ""
    var excluded: [String: String] = [:]
    for (index, line) in text.split(separator: "\n", omittingEmptySubsequences: false).enumerated()
    where !line.allSatisfy(\.isWhitespace) {
      let place = "\(file):\(index + 1)"
      let words = line.split(separator: " ", maxSplits: 1)
      guard words.count == 2, words[0] == "--exclude" else {
        throw .configLine(place: place, "write --exclude <path>=<reason>")
      }
      guard let equals = words[1].firstIndex(of: "="),
        !words[1][words[1].index(after: equals)...].allSatisfy(\.isWhitespace)
      else {
        throw .configLine(
          place: place, "--exclude takes <path>=<reason>: say why the file is left out")
      }
      let written = words[1][..<equals]
      let path = folder + written
      switch pathKind(path) {
      case .file:
        excluded[standardized(path)] = String(words[1][words[1].index(after: equals)...])
      case .folder:
        throw .configLine(place: place, "--exclude \(written) is a folder; name each file")
      case .missing:
        throw .configLine(place: place, "--exclude \(written): no such file")
      }
    }
    self.init(excluded: excluded)
  }
}

func standardized(_ path: String) -> String {
  var components: [Substring] = []
  for component in path.split(separator: "/") where component != "." {
    if component == "..", let last = components.last, last != ".." {
      components.removeLast()
    } else {
      components.append(component)
    }
  }
  let joined = components.joined(separator: "/")
  if path.hasPrefix("/") { return "/" + joined }
  return joined.isEmpty ? "." : joined
}

package struct LintTarget: Sendable {
  package let name: String
  package let manifest: (path: String, text: String)
  package let config: LintConfig

  package init(name: String, manifest: (path: String, text: String), config: LintConfig) {
    self.name = name
    self.manifest = manifest
    self.config = config
  }
}

/// Parts and type names are read from the excluded files and `partSources` too: a part declared there still counts
/// where it is called (decision 40), and a type of the site's own is never read as TypedHTML's.
package func lint(
  _ files: [(path: String, text: String)], partSources: [(path: String, text: String)],
  printsCounts: Bool, target: LintTarget?
) -> LintResult {
  let excluded = target?.config.excluded ?? [:]
  let tokens = files.map { (path: $0.path, tokens: lex($0.text)) }
  let partTokens = partSources.map { (path: $0.path, tokens: lex($0.text)) }
  let builders = (tokens + partTokens).reduce(into: elementTypeNames) {
    $0.formUnion(partDeclarations(in: $1.tokens).map(\.name))
  }
  let declared = (tokens + partTokens).reduce(into: Set<String>()) {
    $0.formUnion(declaredTypeNames($1.tokens))
  }
  let reason = { (path: String) in excluded[standardized(path)] }
  let scanned = tokens.filter { reason($0.path) == nil }
  let example = examplePlace(scanned, partsFrom: partTokens)
  var findings: [String] = []
  var settings: String?
  if let target {
    let manifest = target.manifest
    switch warningsAsErrors(manifest: manifest.text, target: target.name) {
    case .set:
      settings = "target \(target.name) builds with warnings as errors"
    case .refused(let line, let text):
      findings.append("\(manifest.path):\(line): error: \(text)")
    case .unread:
      settings =
        "target \(target.name)'s settings not read: \(manifest.path) declares it other than as .target(name: \"\(target.name)\", …)"
    }
  }
  var sizes: [(file: String, size: BodySize)] = []
  for file in scanned {
    let found = bodyRuleFindings(file.tokens, builders: builders, example: example)
    let consumer = target == nil ? [] : consumerFindings(file.tokens, declared: declared)
    let ordered = (found.findings + consumer).enumerated().sorted {
      ($0.element.line, $0.offset) < ($1.element.line, $1.offset)
    }
    findings += ordered.map { "\(file.path):\($0.element.line): error: \($0.element.text)" }
    sizes += found.sizes.map { (file.path, $0) }
  }
  sizes.sort {
    ($0.size.elements, $1.file, $1.size.line) > ($1.size.elements, $0.file, $0.size.line)
  }
  var output: [String] = []
  if printsCounts {
    output += sizes.filter { $0.size.elements > 0 }.map {
      "\($0.file):\($0.size.line): \($0.size.name): \($0.size.elements)"
    }
  }
  if findings.isEmpty {
    let largest = sizes.first(where: { $0.size.elements > 0 }).map {
      "\($0.size.elements) elements (\($0.file):\($0.size.line) \($0.size.name))"
    }
    let excludedFiles = files.compactMap { file in reason(file.path).map { "\(file.path): \($0)" } }
    var summary =
      "typedhtml-lint: \(files.count - excludedFiles.count) files, largest body \(largest ?? "none"), limit \(bodyElementLimit)"
    if !excludedFiles.isEmpty {
      summary += "; \(excludedFiles.count) excluded (\(excludedFiles.joined(separator: "; ")))"
    }
    if let settings {
      summary += "; \(settings)"
    }
    if target == nil {
      summary += "; consumer rules off: no --target"
    }
    output.append(summary)
  }
  return LintResult(output: output, findings: findings)
}

func examplePlace(
  _ scanned: [(path: String, tokens: [Token])], partsFrom: [(path: String, tokens: [Token])]
) -> String? {
  for files in [scanned, partsFrom] {
    for file in files.sorted(by: { $0.path < $1.path }) {
      if let first = partDeclarations(in: file.tokens).first {
        return "\(file.path):\(first.line)"
      }
    }
  }
  return nil
}
