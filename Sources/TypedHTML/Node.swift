public protocol Node: Sendable {
  func render(into writer: inout HTMLWriter)
}

public protocol Metadata: Node {}

public protocol Flow: Node {}

public protocol PhrasingOrHeading: Flow {}

public protocol Phrasing: PhrasingOrHeading {}

public protocol Heading: PhrasingOrHeading {}

extension Node {
  public func render() -> String {
    var writer = HTMLWriter()
    render(into: &writer)
    return writer.string
  }
}

extension Optional: Node where Wrapped: Node {
  public func render(into writer: inout HTMLWriter) {
    if case .some(let node) = self {
      node.render(into: &writer)
    }
  }
}

extension Optional: Metadata where Wrapped: Metadata {}
extension Optional: Flow where Wrapped: Flow {}
extension Optional: PhrasingOrHeading where Wrapped: PhrasingOrHeading {}
extension Optional: Phrasing where Wrapped: Phrasing {}

extension Array: Node where Element: Node {
  public func render(into writer: inout HTMLWriter) {
    for node in self {
      node.render(into: &writer)
    }
  }
}

extension Array: Metadata where Element: Metadata {}
extension Array: Flow where Element: Flow {}
extension Array: PhrasingOrHeading where Element: PhrasingOrHeading {}
extension Array: Phrasing where Element: Phrasing {}
