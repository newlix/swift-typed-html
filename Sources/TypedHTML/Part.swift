/// A list even for one element, so a part chooses its elements at run time (decision 9).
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
