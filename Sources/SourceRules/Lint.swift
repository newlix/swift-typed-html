// `typedhtml-lint`'s work but reading files and printing, here so a test holds its refusals.

public struct LintUsageError: Error, Equatable, CustomStringConvertible {
  public let description: String

  public init(description: String) {
    self.description = description
  }
}

public struct LintArguments: Equatable, Sendable {
  public let paths: [String]
  public let excluded: [String: String]
  public let counts: Bool
  /// A file of the consumer's that shows a part, named in each finding.
  public let example: String?
  /// Files or folders read only for the part types they declare: the modules the linted one depends on.
  public let partsFrom: [String]
  /// A file of options, `LintConfig`'s, which the build plugin passes.
  public let config: String?
  /// The path of the package's manifest, which the build plugin passes with `target` (decision 46).
  public let manifest: String?
  /// The target the files are, checked in `manifest`.
  public let target: String?

  public init(_ arguments: [String]) throws(LintUsageError) {
    var paths: [String] = []
    var excluded: [String: String] = [:]
    var counts = false
    var example: String?
    var partsFrom: [String] = []
    var config: String?
    var manifest: String?
    var target: String?
    var remaining = arguments[...]
    while let argument = remaining.popFirst() {
      switch argument {
      case "--counts":
        counts = true
      case "--exclude":
        guard let value = remaining.popFirst(), let equals = value.firstIndex(of: "="),
          !value[value.index(after: equals)...].allSatisfy(\.isWhitespace)
        else {
          throw LintUsageError(
            description: "--exclude takes <path>=<reason>: say why the file is left out")
        }
        excluded[String(value[..<equals])] = String(value[value.index(after: equals)...])
      case "--example":
        guard let value = remaining.popFirst(), !value.hasPrefix("-") else {
          throw LintUsageError(description: "--example takes the path of a file that shows a part")
        }
        example = value
      case "--parts-from":
        guard let value = remaining.popFirst(), !value.hasPrefix("-") else {
          throw LintUsageError(
            description: "--parts-from takes the path of a file or folder whose parts count")
        }
        partsFrom.append(value)
      case "--config":
        guard let value = remaining.popFirst(), !value.hasPrefix("-") else {
          throw LintUsageError(description: "--config takes the path of a typedhtml-lint.txt")
        }
        config = value
      case "--manifest":
        guard let value = remaining.popFirst(), !value.hasPrefix("-") else {
          throw LintUsageError(
            description: "--manifest takes the path of the package's Package.swift")
        }
        manifest = value
      case "--target":
        guard let value = remaining.popFirst(), !value.hasPrefix("-") else {
          throw LintUsageError(description: "--target takes the name of the target the files are")
        }
        target = value
      case _ where argument.hasPrefix("-"):
        throw LintUsageError(description: "unknown option \(argument)")
      default:
        paths.append(argument)
      }
    }
    guard !paths.isEmpty else {
      throw LintUsageError(
        description: usage)
    }
    guard (manifest == nil) == (target == nil) else {
      throw LintUsageError(description: "--manifest and --target go together: give both")
    }
    self.paths = paths
    self.excluded = excluded
    self.counts = counts
    self.example = example
    self.partsFrom = partsFrom
    self.config = config
    self.manifest = manifest
    self.target = target
  }
}

let usage =
  "usage: typedhtml-lint [--counts] [--example <path>] [--exclude <path>=<reason>]... [--parts-from <path>]... [--config <path>] [--manifest <path> --target <name>] <path>..."

public struct LintResult: Equatable, Sendable {
  public let output: [String]
  public let findings: [String]
}

/// `typedhtml-lint.txt`: a line each, `--example <path>` or `--exclude <path>=<reason>`, the command line's words,
/// paths from the file's folder (decision 40).
public struct LintConfig: Equatable, Sendable {
  public let example: String?
  /// Left out where a run scans them, as the plugin runs once a target.
  public let excluded: [String: String]

  public static let empty = LintConfig(example: nil, excluded: [:])

  init(example: String?, excluded: [String: String]) {
    self.example = example
    self.excluded = excluded
  }

  /// `file` names the config in a refusal; `root` is its folder.
  public init(_ text: String, file: String, root: String) throws(LintUsageError) {
    var example: String?
    var excluded: [String: String] = [:]
    for (index, line) in text.split(separator: "\n", omittingEmptySubsequences: false).enumerated()
    where !line.allSatisfy(\.isWhitespace) {
      let place = "\(file):\(index + 1)"
      let words = line.split(separator: " ", maxSplits: 1).map(String.init)
      let arguments = try lineArguments(words + ["."], at: place)
      guard arguments.excluded.count + (arguments.example == nil ? 0 : 1) == 1 else {
        throw LintUsageError(
          description: "\(place): write --example <path> or --exclude <path>=<reason>")
      }
      if let path = arguments.example {
        guard example == nil else {
          throw LintUsageError(description: "\(place): a second --example; keep one")
        }
        example = root + "/" + path
      }
      for (path, reason) in arguments.excluded {
        excluded[root + "/" + path] = reason
      }
    }
    self.init(example: example, excluded: excluded)
  }
}

private func lineArguments(_ words: [String], at place: String) throws(LintUsageError)
  -> LintArguments
{
  do {
    return try LintArguments(words)
  } catch {
    throw LintUsageError(description: "\(place): \(error.description)")
  }
}

/// Part names come from every file, the excluded ones and `partSources` too, so a part declared in an excluded file
/// or a module depended on still counts where it is called (decision 40). `manifest` is the file `arguments.manifest`
/// names, read.
public func lint(
  _ files: [(path: String, text: String)], _ arguments: LintArguments,
  partSources: [String], config: LintConfig, manifest: (path: String, text: String)?
) throws(LintUsageError) -> LintResult {
  let paths = Set(files.map(\.path))
  for path in arguments.excluded.keys.sorted() where !paths.contains(path) {
    throw LintUsageError(description: "--exclude \(path): no file scanned has that path; remove it")
  }
  if arguments.example != nil && config.example != nil {
    throw LintUsageError(description: "--example is in the config too; give it in one place")
  }
  let excluded = arguments.excluded.merging(config.excluded) { command, _ in command }
  let example = arguments.example ?? config.example
  let tokens = files.map { (path: $0.path, tokens: lex($0.text)) }
  var builders = tokens.reduce(into: elementTypeNames) {
    $0.formUnion(partTypeNames(in: $1.tokens))
  }
  for source in partSources {
    builders.formUnion(partTypeNames(in: lex(source)))
  }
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
  for file in tokens where excluded[file.path] == nil {
    let scanned = SourceRules.findings(
      file.tokens, builders: builders, example: example)
    findings += scanned.findings.map { "\(file.path):\($0.line): error: \($0.text)" }
    sizes += scanned.sizes.map { (file.path, $0) }
  }
  sizes.sort {
    ($0.size.elements, $1.file, $1.size.line) > ($1.size.elements, $0.file, $0.size.line)
  }
  var output: [String] = []
  if arguments.counts {
    output += sizes.filter { $0.size.elements > 0 }.map {
      "\($0.file):\($0.size.line): \($0.size.name): \($0.size.elements)"
    }
  }
  if findings.isEmpty {
    let largest = sizes.first(where: { $0.size.elements > 0 }).map {
      "\($0.size.elements) elements (\($0.file):\($0.size.line) \($0.size.name))"
    }
    let excludedFiles = files.compactMap { file in excluded[file.path].map { "\(file.path): \($0)" }
    }
    var summary =
      "typedhtml-lint: \(files.count - excludedFiles.count) files, largest body \(largest ?? "none"), limit \(bodyElementLimit)"
    if !excludedFiles.isEmpty {
      summary += "; \(excludedFiles.count) excluded (\(excludedFiles.joined(separator: "; ")))"
    }
    if let settings {
      summary += "; \(settings)"
    }
    output.append(summary)
  }
  return LintResult(output: output, findings: findings)
}
