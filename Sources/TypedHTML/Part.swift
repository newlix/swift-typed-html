/// A component that stands where flow content does, writing its `content` in order: one element, or siblings of
/// different elements (a field's label, input and help line), each chosen at run time (decision 9).
public protocol FlowPart: Flow {
  var content: [any Flow] { get }
}

extension FlowPart {
  public func render(into writer: inout HTMLWriter) {
    for node in content {
      node.render(into: &writer)
    }
  }
}

/// A component that stands where phrasing content does, writing its `content` in order (decision 9).
public protocol PhrasingPart: Phrasing {
  var content: [any Phrasing] { get }
}

extension PhrasingPart {
  public func render(into writer: inout HTMLWriter) {
    for node in content {
      node.render(into: &writer)
    }
  }
}
