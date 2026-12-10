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

  public init(_ arguments: [String]) throws(LintUsageError) {
    var paths: [String] = []
    var excluded: [String: String] = [:]
    var counts = false
    var example: String?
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
    self.paths = paths
    self.excluded = excluded
    self.counts = counts
    self.example = example
  }
}

let usage =
  "usage: typedhtml-lint [--counts] [--example <path>] [--exclude <path>=<reason>]... <path>..."

public struct LintResult: Equatable, Sendable {
  public let output: [String]
  public let findings: [String]
}

/// Part names come from every file, the excluded ones too, so a part declared in an excluded file still counts where
/// it is called (decision 40).
public func lint(_ files: [(path: String, text: String)], _ arguments: LintArguments)
  throws(LintUsageError) -> LintResult
{
  let paths = Set(files.map(\.path))
  for path in arguments.excluded.keys.sorted() where !paths.contains(path) {
    throw LintUsageError(description: "--exclude \(path): no file scanned has that path; remove it")
  }
  let tokens = files.map { (path: $0.path, tokens: lex($0.text)) }
  let builders = tokens.reduce(into: elementTypeNames) {
    $0.formUnion(partTypeNames(in: $1.tokens))
  }
  var findings: [String] = []
  var sizes: [(file: String, size: BodySize)] = []
  for file in tokens where arguments.excluded[file.path] == nil {
    let scanned = SourceRules.findings(
      file.tokens, builders: builders, example: arguments.example)
    findings += scanned.findings.map { "\(file.path):\($0.text)" }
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
    output.append(
      "typedhtml-lint: \(files.count - arguments.excluded.count) files, largest body \(largest ?? "none"), limit \(bodyElementLimit)"
    )
  }
  return LintResult(output: output, findings: findings)
}
