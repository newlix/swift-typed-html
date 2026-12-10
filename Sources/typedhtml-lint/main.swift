// `swift run typedhtml-lint [--counts] [--exclude <path>=<reason>]... <path>...`: decision 40's body size rule over
// the Swift files of each path (a file, or a directory read recursively but its hidden directories and `.build`).
// Counts each body's element and part init calls (the library's elements, and the types the files declare as
// `FlowPart` or `PhrasingPart`) and prints one line per body over the limit; exits 1 when there is one, 2 on a
// usage error. `--exclude` names a file left out and why, so the reason stands beside it in the gate that runs this;
// one naming no file scanned is refused, as a stale exclusion hides nothing and misleads. `--counts` prints every
// body that builds an element, the largest first.
import Foundation
import SourceRules

func swiftFiles(under path: String) throws -> [String] {
  var isDirectory: ObjCBool = false
  guard FileManager.default.fileExists(atPath: path, isDirectory: &isDirectory) else {
    throw LintUsageError(description: "\(path): no such file or directory")
  }
  guard isDirectory.boolValue else { return [path] }
  var files: [String] = []
  for entry in try FileManager.default.contentsOfDirectory(atPath: path).sorted()
  where !entry.hasPrefix(".") {
    let child = path.hasSuffix("/") ? path + entry : path + "/" + entry
    var childIsDirectory: ObjCBool = false
    _ = FileManager.default.fileExists(atPath: child, isDirectory: &childIsDirectory)
    if childIsDirectory.boolValue {
      files += try swiftFiles(under: child)
    } else if entry.hasSuffix(".swift") {
      files.append(child)
    }
  }
  return files
}

func run(_ arguments: [String]) throws -> Int32 {
  let arguments = try LintArguments(arguments)
  let files = try arguments.paths.flatMap(swiftFiles(under:)).map {
    (path: $0, text: try String(contentsOfFile: $0, encoding: .utf8))
  }
  let result = try lint(files, arguments)
  for line in result.output {
    print(line)
  }
  for finding in result.findings {
    FileHandle.standardError.write(Data((finding + "\n").utf8))
  }
  return result.findings.isEmpty ? 0 : 1
}

do {
  exit(try run(Array(CommandLine.arguments.dropFirst())))
} catch {
  FileHandle.standardError.write(Data("typedhtml-lint: \(error)\n".utf8))
  exit(2)
}
