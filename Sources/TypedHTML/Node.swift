/// Anything TypedHTML writes: an element, a text, a part, or nothing (`Optional.none`).
public protocol Node: Sendable {
  func render(into writer: inout HTMLWriter)
}

/// Content of a document's `head`.
public protocol Metadata: Node {}

/// The specification's flow content: what a `div` or a `body` takes.
public protocol Flow: Node {}

/// Phrasing content or heading content: what a `summary` or a `legend` takes.
public protocol PhrasingOrHeading: Flow {}

/// The specification's phrasing content: what a `p` or a `span` takes. Phrasing is flow too.
public protocol Phrasing: PhrasingOrHeading {}

/// An `h1` to `h6` element: what an `hgroup` takes as its heading.
public protocol Heading: PhrasingOrHeading {}

extension Node {
  /// The markup this node writes.
  public func render() -> String {
    var writer = HTMLWriter()
    render(into: &writer)
    return writer.string
  }
}

// Nothing where a value is absent, so a child that may be missing is written `detail.map { P(...) }`.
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

// Siblings made by a loop, written in place: `items.map { Li(...) }`.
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
