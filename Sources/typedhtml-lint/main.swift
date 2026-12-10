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
  if let example = arguments.example, !FileManager.default.fileExists(atPath: example) {
    throw LintUsageError(
      description: "--example \(example): no such file; name the file that shows a part")
  }
  let files = try arguments.paths.flatMap(swiftFiles(under:)).map {
    (path: $0, text: try String(contentsOfFile: $0, encoding: .utf8))
  }
  let partSources = try arguments.partsFrom.flatMap(swiftFiles(under:)).map {
    try String(contentsOfFile: $0, encoding: .utf8)
  }
  var config = LintConfig.empty
  if let path = arguments.config {
    let root = (path as NSString).deletingLastPathComponent
    config = try LintConfig(
      String(contentsOfFile: path, encoding: .utf8), file: path, root: root.isEmpty ? "." : root)
    for named in [config.example].compactMap(\.self) + config.excluded.keys.sorted()
    where !FileManager.default.fileExists(atPath: named) {
      throw LintUsageError(
        description: "\(path): \(named): no such file; name it from the file's folder")
    }
  }
  let manifest = try arguments.manifest.map {
    (path: $0, text: try String(contentsOfFile: $0, encoding: .utf8))
  }
  let result = try lint(
    files, arguments, partSources: partSources, config: config, manifest: manifest)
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
