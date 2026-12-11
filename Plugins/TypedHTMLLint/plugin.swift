import Foundation
import PackagePlugin

/// Decision 40: `typedhtml-lint` over the target's sources on every build, its refusals the build's errors; decision
/// 46: the target's settings in the manifest. The tool reads the `typedhtml-lint.txt` beside the manifest, an input
/// here so an edit to it runs the command again.
@main
struct TypedHTMLLint: BuildToolPlugin {
  func createBuildCommands(context: PluginContext, target: Target) throws -> [Command] {
    guard let module = target.sourceModule else { return [] }
    let sources = module.sourceFiles(withSuffix: "swift").map(\.url)
    guard !sources.isEmpty else { return [] }
    // TypedHTML's own names are TypedHTML's: read with --parts-from, a module's declarations are the site's own, which
    // the consumer rules then let pass (decision 40). It declares no part.
    let dependencies = module.recursiveTargetDependencies.compactMap(\.sourceModule).filter {
      $0.name != "TypedHTML"
    }
    let manifest = context.package.directoryURL.appending(path: "Package.swift")
    let config = context.package.directoryURL.appending(path: "typedhtml-lint.txt")
    let arguments =
      ["--manifest", manifest.path, "--target", target.name]
      + dependencies.flatMap { ["--parts-from", $0.directoryURL.path] }
    // An input that is not there fails the build ("Build input file cannot be found").
    let inputs =
      sources + [manifest] + (FileManager.default.fileExists(atPath: config.path) ? [config] : [])
      + dependencies.flatMap { $0.sourceFiles(withSuffix: "swift").map(\.url) }
    return [
      .buildCommand(
        displayName: "typedhtml-lint \(target.name)",
        executable: try context.tool(named: "typedhtml-lint").url,
        arguments: arguments + sources.map(\.path), inputFiles: inputs, outputFiles: [])
    ]
  }
}
