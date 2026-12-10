// The values decision 3's elements take that are not elements themselves: what the generated `Tr`, `Select`, `Dl`, `DlDiv`,
// `Table`, `Figure`, `Video`, `Audio` and `Ruby` hold in their fields (decisions 18 and 20).

/// A cell of a table row: a `Th` or a `Td`, what `Tr(cells:)` takes.
public protocol TableCell: Node {}

/// What a `Select` lists: an `Option`, an `Optgroup`, or an `Hr` between them.
public protocol SelectOption: Node {}

/// One name-value group of a `Dl`: one or more terms, then one or more details (grouping-content.html). The first of
/// each is a parameter of its own, so a group lacking either does not compile.
public struct DlGroup: Sendable {
  let terms: [Dt]
  let details: [Dd]

  public init(term: Dt, otherTerms: [Dt] = [], detail: Dd, otherDetails: [Dd] = []) {
    terms = [term] + otherTerms
    details = [detail] + otherDetails
  }

  func render(into writer: inout HTMLWriter) {
    for term in terms {
      term.render(into: &writer)
    }
    for detail in details {
      detail.render(into: &writer)
    }
  }

  func walk(_ walker: inout PageWalker) {
    walker.visit(terms)
    walker.visit(details)
  }
}

/// A `Dl`'s groups, in one form for the whole list (grouping-content.html: "Zero or more groups each consisting of
/// one or more dt elements followed by one or more dd elements", or "One or more div elements"): bare, or each in a
/// `DlDiv`, which takes the global attributes (a row a stylesheet lays out by `dl > div`; decision 20).
public enum DlGroups: Sendable {
  case bare([DlGroup])
  case divs([DlDiv])

  func render(into writer: inout HTMLWriter) {
    switch self {
    case .bare(let groups):
      for group in groups {
        group.render(into: &writer)
      }
    case .divs(let divs):
      for div in divs {
        div.render(into: &writer)
      }
    }
  }

  func walk(_ walker: inout PageWalker) {
    switch self {
    case .bare(let groups):
      for group in groups {
        group.walk(&walker)
      }
    case .divs(let divs): walker.visit(divs)
    }
  }
}

/// A table's rows: in `tbody` groups, or directly in the table (tables.html: "either zero or more tbody elements or
/// one or more tr elements").
public enum TableRows: Sendable {
  case bodies([Tbody])
  case rows([Tr])

  func render(into writer: inout HTMLWriter) {
    switch self {
    case .bodies(let bodies):
      for body in bodies {
        body.render(into: &writer)
      }
    case .rows(let rows):
      for row in rows {
        row.render(into: &writer)
      }
    }
  }

  func walk(_ walker: inout PageWalker) {
    switch self {
    case .bodies(let bodies): walker.visit(bodies)
    case .rows(let rows): walker.visit(rows)
    }
  }
}

/// Where a `Figure`'s caption stands: before its content or after it (grouping-content.html allows no other place).
public enum FigureCaption: Sendable {
  case first(Figcaption)
  case last(Figcaption)

  func renderBefore(into writer: inout HTMLWriter) {
    if case .first(let caption) = self {
      caption.render(into: &writer)
    }
  }

  func renderAfter(into writer: inout HTMLWriter) {
    if case .last(let caption) = self {
      caption.render(into: &writer)
    }
  }

  func walkBefore(_ walker: inout PageWalker) {
    if case .first(let caption) = self {
      walker.visit(caption)
    }
  }

  func walkAfter(_ walker: inout PageWalker) {
    if case .last(let caption) = self {
      walker.visit(caption)
    }
  }
}

/// What a `Video` or an `Audio` plays: one `src`, or `source` children for the browser to choose from (media.html: a
/// media element with a `src` takes no `source`).
public enum MediaResource: Sendable {
  case src(URLValue)
  case sources([MediaSource])

  func renderAttributes<Writer: AttributeWriter & ~Copyable>(into writer: inout Writer) {
    if case .src(let src) = self {
      writer.url("src", src)
    }
  }

  func render(into writer: inout HTMLWriter) {
    if case .sources(let sources) = self {
      for source in sources {
        source.render(into: &writer)
      }
    }
  }

  func walk(_ walker: inout PageWalker) {
    if case .sources(let sources) = self {
      walker.visit(sources)
    }
  }
}

/// The `rp` elements around a `Ruby`'s annotation, for a browser that does not show ruby: `open` before the `rt`,
/// `close` after it.
public struct RubyParentheses: Sendable {
  let open: Rp
  let close: Rp

  public init(open: Rp, close: Rp) {
    self.open = open
    self.close = close
  }

  func renderBefore(into writer: inout HTMLWriter) {
    open.render(into: &writer)
  }

  func renderAfter(into writer: inout HTMLWriter) {
    close.render(into: &writer)
  }

  func walkBefore(_ walker: inout PageWalker) {
    walker.visit(open)
  }

  func walkAfter(_ walker: inout PageWalker) {
    walker.visit(close)
  }
}
