// `typedhtml-lint`'s work but reading files and printing, here so a test holds its refusals.

/// `description` is what the tool prints.
package enum LintUsageError: Error, Equatable, CustomStringConvertible {
  /// A refusal of the command line or of a path it names, after the tool's name.
  case commandLine(String)
  /// The usage line, below the refusal that sends the reader to it, if any.
  case usage(String?)
  /// A refusal of a config line at its place, `<file>:<line>`, as the compiler's errors are.
  case configLine(place: String, String)

  package var description: String {
    switch self {
    case .commandLine(let message): "typedhtml-lint: \(message)"
    case .usage(let message): (message.map { "typedhtml-lint: \($0)\n" } ?? "") + usageLine
    case .configLine(let place, let message): "\(place): error: \(message)"
    }
  }
}

/// The command line. A part to show is found (`examplePlace`) and a file left out is a line of the config, so neither
/// is an option: each is given in one place.
package struct LintArguments: Sendable {
  package let paths: [String]
  package let printsCounts: Bool
  /// Files or folders read only for the part types and type names they declare: the modules the linted one depends
  /// on, TypedHTML not among them, as a name a module declares is the site's own (`consumerFindings`).
  package let partsFrom: [String]
  /// `--target` and `--manifest`, which go together: the target the files are, checked in the package's manifest
  /// (decision 46), beside which is the config (`configPath`). A run given one judges a consumer's sources
  /// (`consumerFindings`), as the plugin's does.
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

/// Each option that takes a value, and what its refusal says it takes.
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

/// The config a run reads, when it is there: `typedhtml-lint.txt` beside the manifest (decision 40).
package func configPath(manifest: String) -> String {
  guard let slash = manifest.lastIndex(of: "/") else { return "typedhtml-lint.txt" }
  return manifest[...slash] + "typedhtml-lint.txt"
}

/// `typedhtml-lint.txt`: a line each, `--exclude <path>=<reason>`, paths from the file's folder (decision 40).
package struct LintConfig: Equatable, Sendable {
  package enum PathKind: Sendable {
    case file
    case folder
    case missing
  }

  /// Left out where a run scans them, as the plugin runs once a target; each path `standardized`.
  package let excluded: [String: String]

  package static let empty = LintConfig(excluded: [:])

  init(excluded: [String: String]) {
    self.excluded = excluded
  }

  /// `file` is the config's path, named in a refusal with the line; `pathKind` says what is at a path a line names.
  package init(_ text: String, file: String, pathKind: (String) -> PathKind) throws(LintUsageError)
  {
    // A config in the current folder names paths as a run there scans them, with no folder before them.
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

/// `path` with each `.` and empty component dropped and each `..` taking the one before it away, as written, not
/// as the file system resolves it: `./Sources//Kit/../x.swift` is `Sources/x.swift`. A leading `/` stays, and so do
/// the `..` a relative path starts with.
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

/// A run given `--target`: a consumer's target, its sources judged by the consumer rules too.
package struct LintTarget: Sendable {
  package let name: String
  /// The package's manifest, read, where the target's settings are checked (decision 46).
  package let manifest: (path: String, text: String)
  /// The `typedhtml-lint.txt` beside the manifest, `.empty` where there is none.
  package let config: LintConfig

  package init(name: String, manifest: (path: String, text: String), config: LintConfig) {
    self.name = name
    self.manifest = manifest
    self.config = config
  }
}

/// Part names and declared type names come from every file, the excluded ones and `partSources` too, so a part
/// declared in an excluded file or a module depended on still counts where it is called (decision 40), and a type of
/// the site's own is never read as TypedHTML's. `printsCounts` is `--counts`: each body's size first in `output`.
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

/// The part each refusal points to, `<file>:<line>`: the first `FlowPart` or `PhrasingPart` declared in the files the
/// run scans, by path, else in those of `--parts-from`; none, and a refusal names none.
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
