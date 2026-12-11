// `typedhtml-lint`'s work but reading files and printing, here so a test holds its refusals.

/// `description` is what the tool prints: a config line's refusal at its place, as the compiler's errors are, and the
/// command line's after the tool's name, with the usage line below it where `showsUsage`.
package struct LintUsageError: Error, Equatable, CustomStringConvertible {
  /// `<file>:<line>` of a config line, or nil for the command line.
  package let place: String?
  package let message: String?
  package let showsUsage: Bool

  package init(place: String? = nil, _ message: String?, showsUsage: Bool = false) {
    self.place = place
    self.message = message
    self.showsUsage = showsUsage
  }

  package var description: String {
    if let place { return "\(place): error: \(message ?? "")" }
    return [message.map { "typedhtml-lint: \($0)" }, showsUsage ? usage : nil].compactMap(\.self)
      .joined(separator: "\n")
  }
}

/// The command line. A part to show is found (`examplePlace`) and a file left out is a line of the config, so neither
/// is an option: each is given in one place.
package struct LintArguments: Equatable, Sendable {
  package let paths: [String]
  package let printsCounts: Bool
  /// Files or folders read only for the part types and type names they declare: the modules the linted one depends
  /// on, TypedHTML not among them, as a name a module declares is the site's own (`consumerFindings`).
  package let partsFrom: [String]
  /// The path of the package's manifest, which the build plugin passes with `target` (decision 46); the config is the
  /// `typedhtml-lint.txt` beside it (`configPath`).
  package let manifest: String?
  /// The target the files are, checked in `manifest`. A run given one judges a consumer's sources
  /// (`consumerFindings`), as the plugin's does.
  package let target: String?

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
        throw LintUsageError("unknown option \(argument)", showsUsage: true)
      }
      guard let value = remaining.popFirst(), !value.hasPrefix("-") else {
        throw LintUsageError("\(argument) takes \(takes)")
      }
      switch argument {
      case "--parts-from": partsFrom.append(value)
      case "--manifest": manifest = value
      default: target = value
      }
    }
    guard !paths.isEmpty else { throw LintUsageError(nil, showsUsage: true) }
    guard (manifest == nil) == (target == nil) else {
      throw LintUsageError("--manifest and --target go together: give both")
    }
    self.paths = paths
    self.printsCounts = printsCounts
    self.partsFrom = partsFrom
    self.manifest = manifest
    self.target = target
  }
}

/// Each option that takes a value, and what its refusal says it takes.
private let optionValues = [
  "--parts-from": "the path of a file or folder whose parts and type names count",
  "--manifest": "the path of the package's Package.swift",
  "--target": "the name of the target the files are",
]

let usage =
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
        throw LintUsageError(place: place, "write --exclude <path>=<reason>")
      }
      guard let equals = words[1].firstIndex(of: "="),
        !words[1][words[1].index(after: equals)...].allSatisfy(\.isWhitespace)
      else {
        throw LintUsageError(
          place: place, "--exclude takes <path>=<reason>: say why the file is left out")
      }
      let written = words[1][..<equals]
      let path = folder + written
      switch pathKind(path) {
      case .file:
        excluded[standardized(path)] = String(words[1][words[1].index(after: equals)...])
      case .folder:
        throw LintUsageError(place: place, "--exclude \(written) is a folder; name each file")
      case .missing:
        throw LintUsageError(place: place, "--exclude \(written): no such file")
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

/// Part names and declared type names come from every file, the excluded ones and `partSources` too, so a part
/// declared in an excluded file or a module depended on still counts where it is called (decision 40), and a type of
/// the site's own is never read as TypedHTML's. `manifest` is the file `arguments.manifest`
/// names, read.
package func lint(
  _ files: [(path: String, text: String)], arguments: LintArguments,
  partSources: [(path: String, text: String)], config: LintConfig,
  manifest: (path: String, text: String)?
) -> LintResult {
  let excluded = config.excluded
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
  if let manifest, let target = arguments.target {
    switch warningsAsErrors(manifest: manifest.text, target: target) {
    case .set:
      settings = "target \(target) builds with warnings as errors"
    case .refused(let line, let text):
      findings.append("\(manifest.path):\(line): error: \(text)")
    case .unread:
      settings =
        "target \(target)'s settings not read: \(manifest.path) declares it other than as .target(name: \"\(target)\", …)"
    }
  }
  var sizes: [(file: String, size: BodySize)] = []
  for file in scanned {
    let found = bodyRuleFindings(file.tokens, builders: builders, example: example)
    let consumer =
      arguments.target == nil ? [] : consumerFindings(file.tokens, declared: declared)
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
  if arguments.printsCounts {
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
    if arguments.target == nil {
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
