/// A component that stands where flow content does, writing its `content`.
public protocol FlowPart: Flow {
  associatedtype Content: Flow
  var content: Content { get }
}

extension FlowPart {
  public func render(into writer: inout HTMLWriter) {
    content.render(into: &writer)
  }
}

/// A component that stands where phrasing content does, writing its `content`.
public protocol PhrasingPart: Phrasing {
  associatedtype Content: Phrasing
  var content: Content { get }
}

extension PhrasingPart {
  public func render(into writer: inout HTMLWriter) {
    content.render(into: &writer)
  }
}
