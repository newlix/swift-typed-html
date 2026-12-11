import Foundation
import SourceRules

func swiftFiles(under path: String) throws -> [String] {
  var isDirectory: ObjCBool = false
  guard FileManager.default.fileExists(atPath: path, isDirectory: &isDirectory) else {
    throw LintUsageError("\(path): no such file or directory")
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

func pathKind(_ path: String) -> LintConfig.PathKind {
  var isDirectory: ObjCBool = false
  guard FileManager.default.fileExists(atPath: path, isDirectory: &isDirectory) else {
    return .missing
  }
  return isDirectory.boolValue ? .folder : .file
}

func read(_ path: String) throws -> (path: String, text: String) {
  (path, try String(contentsOfFile: path, encoding: .utf8))
}

func run(_ arguments: [String]) throws -> Int32 {
  let arguments = try LintArguments(arguments)
  let files = try arguments.paths.flatMap(swiftFiles(under:)).map(read)
  let partSources = try arguments.partsFrom.flatMap(swiftFiles(under:)).map(read)
  let manifest = try arguments.manifest.map(read)
  var config = LintConfig.empty
  if let manifest = arguments.manifest, pathKind(configPath(manifest: manifest)) == .file {
    let file = try read(configPath(manifest: manifest))
    config = try LintConfig(file.text, file: file.path, pathKind: pathKind)
  }
  let result = lint(
    files, arguments: arguments, partSources: partSources, config: config, manifest: manifest)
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
} catch let error as LintUsageError {
  FileHandle.standardError.write(Data("\(error)\n".utf8))
  exit(2)
} catch {
  FileHandle.standardError.write(Data("typedhtml-lint: \(error)\n".utf8))
  exit(2)
}
