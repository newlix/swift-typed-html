// What `typedhtml-lint` does between reading its arguments and its files and printing (decision 40): here, so a test
// holds its refusals; the executable only walks the paths, reads the files and prints.

/// A refusal of the tool's arguments, printed after `typedhtml-lint: ` and exiting 2.
public struct LintUsageError: Error, Equatable, CustomStringConvertible {
  public let description: String

  public init(description: String) {
    self.description = description
  }
}

/// The tool's arguments: `[--counts] [--exclude <path>=<reason>]... <path>...`.
public struct LintArguments: Equatable, Sendable {
  public let paths: [String]
  /// Each file left out, with why.
  public let excluded: [String: String]
  public let counts: Bool

  public init(_ arguments: [String]) throws(LintUsageError) {
    var paths: [String] = []
    var excluded: [String: String] = [:]
    var counts = false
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
      case _ where argument.hasPrefix("-"):
        throw LintUsageError(description: "unknown option \(argument)")
      default:
        paths.append(argument)
      }
    }
    guard !paths.isEmpty else {
      throw LintUsageError(
        description: "usage: typedhtml-lint [--counts] [--exclude <path>=<reason>]... <path>...")
    }
    self.paths = paths
    self.excluded = excluded
    self.counts = counts
  }
}

/// What the tool prints: `output` on standard output, `findings` on standard error, which exit 1 when any.
public struct LintResult: Equatable, Sendable {
  public let output: [String]
  public let findings: [String]
}

/// Decision 40's rule over `files` (each path scanned and its text) as `arguments` ask: part names are gathered from
/// every file, the excluded ones too, and bodies counted in every file but those. Refuses an exclusion naming no file.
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
    findings += bodySizeFindings(file.tokens, builders: builders).map { "\(file.path):\($0)" }
    sizes += bodySizes(file.tokens, builders: builders).map { (file.path, $0) }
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
