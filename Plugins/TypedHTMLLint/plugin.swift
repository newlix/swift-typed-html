import Foundation
import PackagePlugin

/// Decision 40: `typedhtml-lint` over the target's sources on every build, its refusals the build's errors.
@main
struct TypedHTMLLint: BuildToolPlugin {
  func createBuildCommands(context: PluginContext, target: Target) throws -> [Command] {
    guard let module = target.sourceModule else { return [] }
    let sources = module.sourceFiles(withSuffix: "swift").map(\.url)
    guard !sources.isEmpty else { return [] }
    let dependencies = module.recursiveTargetDependencies.compactMap(\.sourceModule)
    let config = context.package.directoryURL.appending(path: "typedhtml-lint.txt")
    var arguments = dependencies.flatMap { ["--parts-from", $0.directoryURL.path] }
    var inputs = sources + dependencies.flatMap { $0.sourceFiles(withSuffix: "swift").map(\.url) }
    if FileManager.default.fileExists(atPath: config.path) {
      arguments += ["--config", config.path]
      inputs.append(config)
    }
    return [
      .buildCommand(
        displayName: "typedhtml-lint \(target.name)",
        executable: try context.tool(named: "typedhtml-lint").url,
        arguments: arguments + sources.map(\.path), inputFiles: inputs, outputFiles: [])
    ]
  }
}
