/// htmx's attributes (spec/htmx/, htmx 2.0.11), the `hx:` of every element ARIA in HTML lets carry `aria-*`
/// (decision 27): `Hx(request: .post("/subscribe"), target: .id(list), swap: HxSwap(.beforeend))`. One request at
/// most, so its verb and URL are one value. A selector that names an element by its id is `.id(ID)`, the value the
/// element's `id` takes. What htmx reads that `Hx` lacks (`hx-swap-oob`, `hx-ext`) goes through `attributes:`.
public struct Hx: Sendable {
  let storage: Storage

  /// Traps on a selector htmx would read otherwise than written: `.inherit` where htmx does not merge (`target`,
  /// `sync`), `.this` in a `disabledElt` list of several (hx-disabled-elt.html: "except for this"), and a `.css` that
  /// is one id (`.id`) or starts with htmx's keyword (`.closest`).
  public init(
    request: HxRequest? = nil,
    target: HxSelector? = nil,
    swap: HxSwap? = nil,
    trigger: [HxTrigger] = [],
    select: CSSSelector? = nil,
    vals: [String: String] = [:],
    confirm: String? = nil,
    indicator: [HxSelector] = [],
    pushURL: HxPushURL? = nil,
    boost: Bool? = nil,
    disabledElt: [HxSelector] = [],
    include: [HxSelector] = [],
    params: HxParams? = nil,
    headers: [String: String] = [:],
    sync: HxSync? = nil,
    fileID: StaticString = #fileID,
    line: UInt = #line
  ) {
    let site = CallSite(fileID: fileID, line: line)
    site.require(
      target != .inherit && sync?.element != .inherit,
      "Hx: .inherit names what an ancestor's list names, so it stands only in include, indicator or disabledElt"
    )
    site.require(
      disabledElt.count < 2 || !disabledElt.contains(.this),
      "Hx disabledElt: htmx takes .this alone, not in a list: give it alone or name the element")
    for selector in [target, sync?.element].compactMap({ $0 }) + indicator + disabledElt + include {
      selector.check(at: site)
    }
    select?.check(at: site)
    storage = Storage(
      request: request,
      target: target,
      swap: swap,
      trigger: trigger,
      select: select,
      vals: vals,
      confirm: confirm,
      indicator: indicator,
      pushURL: pushURL,
      boost: boost,
      disabledElt: disabledElt,
      include: include,
      params: params,
      headers: headers,
      sync: sync)
  }

  func render<Writer: AttributeWriter & ~Copyable>(into writer: inout Writer) {
    storage.render(into: &writer)
  }

  /// What `hx:` holds, behind one reference (decision 31).
  final class Storage: Sendable {
    let request: HxRequest?
    let target: HxSelector?
    let swap: HxSwap?
    let trigger: [HxTrigger]
    let select: CSSSelector?
    let vals: [String: String]
    let confirm: String?
    let indicator: [HxSelector]
    let pushURL: HxPushURL?
    let boost: Bool?
    let disabledElt: [HxSelector]
    let include: [HxSelector]
    let params: HxParams?
    let headers: [String: String]
    let sync: HxSync?

    init(
      request: HxRequest?,
      target: HxSelector?,
      swap: HxSwap?,
      trigger: [HxTrigger],
      select: CSSSelector?,
      vals: [String: String],
      confirm: String?,
      indicator: [HxSelector],
      pushURL: HxPushURL?,
      boost: Bool?,
      disabledElt: [HxSelector],
      include: [HxSelector],
      params: HxParams?,
      headers: [String: String],
      sync: HxSync?
    ) {
      self.request = request
      self.target = target
      self.swap = swap
      self.trigger = trigger
      self.select = select
      self.vals = vals
      self.confirm = confirm
      self.indicator = indicator
      self.pushURL = pushURL
      self.boost = boost
      self.disabledElt = disabledElt
      self.include = include
      self.params = params
      self.headers = headers
      self.sync = sync
    }

    func render<Writer: AttributeWriter & ~Copyable>(into writer: inout Writer) {
      request?.render(into: &writer)
      writer.attribute("hx-target", target?.text)
      writer.namedIDs("hx-target", target.map { $0.ids } ?? [])
      writer.attribute("hx-swap", swap?.text)
      writer.attribute(
        "hx-trigger", trigger.isEmpty ? nil : trigger.map(\.text).joined(separator: ", "))
      writer.namedIDs("hx-trigger", trigger.flatMap(\.ids))
      writer.attribute("hx-select", select?.value)
      writer.attribute("hx-vals", vals.isEmpty ? nil : json(vals))
      writer.attribute("hx-confirm", confirm)
      writer.attribute("hx-indicator", list(indicator))
      writer.namedIDs("hx-indicator", indicator.flatMap(\.ids))
      writer.attribute("hx-push-url", pushURL?.text)
      writer.trueFalse("hx-boost", boost)
      writer.attribute("hx-disabled-elt", list(disabledElt))
      writer.namedIDs("hx-disabled-elt", disabledElt.flatMap(\.ids))
      writer.attribute("hx-include", list(include))
      writer.namedIDs("hx-include", include.flatMap(\.ids))
      writer.attribute("hx-params", params?.text)
      writer.attribute("hx-headers", headers.isEmpty ? nil : json(headers))
      writer.attribute("hx-sync", sync?.text)
      writer.namedIDs("hx-sync", sync.map { $0.element.ids } ?? [])
    }

    private func list(_ selectors: [HxSelector]) -> String? {
      selectors.isEmpty ? nil : selectors.map(\.text).joined(separator: ", ")
    }
  }
}

/// The attributes `Hx` writes, which `attributes:` and `dataset:` (htmx reads `data-hx-*` as `hx-*`) refuse
/// (decision 28).
let hxAttributeNames: Set<String> = [
  "hx-get", "hx-post", "hx-put", "hx-patch", "hx-delete", "hx-target", "hx-swap", "hx-trigger",
  "hx-select", "hx-vals", "hx-confirm", "hx-indicator", "hx-push-url", "hx-boost",
  "hx-disabled-elt",
  "hx-include", "hx-params", "hx-headers", "hx-sync",
]

/// The request an element issues: its verb, as htmx's `hx-get` … `hx-delete`, and its URL.
public enum HxRequest: Sendable {
  case get(URLValue)
  case post(URLValue)
  case put(URLValue)
  case patch(URLValue)
  case delete(URLValue)

  func render<Writer: AttributeWriter & ~Copyable>(into writer: inout Writer) {
    switch self {
    case .get(let url): writer.url("hx-get", url)
    case .post(let url): writer.url("hx-post", url)
    case .put(let url): writer.url("hx-put", url)
    case .patch(let url): writer.url("hx-patch", url)
    case .delete(let url): writer.url("hx-delete", url)
    }
  }
}

/// A CSS selector: a literal, interpolated or not, so a `String` variable never stands where one belongs. The
/// elements an htmx attribute names are an `HxSelector`, whose `.id` names one element by its `ID`.
public struct CSSSelector: Hashable, Sendable, ExpressibleByStringInterpolation {
  let value: String

  /// An empty selector traps where `Hx`, `HxSwap` or `HxTrigger` takes it, naming that line (decision 32).
  public init(stringLiteral value: String) {
    self.value = value
  }

  func check(at site: CallSite) {
    site.require(
      !value.allSatisfy(\.isWhitespace), "CSSSelector \"\(value)\": give the selector, as in \"tr\""
    )
  }

  public init(stringInterpolation: DefaultStringInterpolation) {
    self.init(stringLiteral: String(stringInterpolation: stringInterpolation))
  }
}

/// htmx's extended CSS selector (hx-target.html, hx-include.html, hx-indicator.html, hx-disabled-elt.html): the
/// element an attribute names.
public enum HxSelector: Hashable, Sendable {
  /// The element the attribute is on.
  case this
  /// The element with this id, written `#id`.
  case id(ID)
  /// Every element the CSS selector matches in the document.
  case css(CSSSelector)
  /// The closest ancestor, or the element itself, that matches.
  case closest(CSSSelector)
  /// The first descendant that matches.
  case find(CSSSelector)
  /// The first element after this one in the document that matches.
  case next(CSSSelector)
  /// The first element before this one in the document that matches.
  case previous(CSSSelector)
  /// The next element sibling (htmx's bare `next`; Swift has no `case next` beside `case next(_:)`).
  case nextSibling
  /// The previous element sibling (htmx's bare `previous`).
  case previousSibling
  /// What the closest ancestor's same attribute names, merged with the list it stands in.
  case inherit

  var text: String { text(parenthesized: false) }

  /// The id `.id` names, for the page check's references (decision 33).
  var ids: [ID] {
    if case .id(let id) = self { [id] } else { [] }
  }

  /// The selector as htmx reads it; in `hx-trigger`'s `from:` a CSS selector holding whitespace goes in parentheses
  /// (hx-trigger.html: "from:(form input) or from:closest (form input)").
  func text(parenthesized: Bool) -> String {
    func css(_ selector: CSSSelector) -> String {
      parenthesized && selector.value.contains(where: \.isWhitespace)
        ? "(\(selector.value))" : selector.value
    }
    switch self {
    case .this: return "this"
    case .id(let id): return "#" + cssIdentifier(id.value)
    case .css(let selector): return css(selector)
    case .closest(let selector): return "closest " + css(selector)
    case .find(let selector): return "find " + css(selector)
    case .next(let selector): return "next " + css(selector)
    case .previous(let selector): return "previous " + css(selector)
    case .nextSibling: return "next"
    case .previousSibling: return "previous"
    case .inherit: return "inherit"
    }
  }

  func check(at site: CallSite) {
    switch self {
    case .id(let id): id.check(at: site)
    case .closest(let selector), .find(let selector), .next(let selector),
      .previous(let selector):
      selector.check(at: site)
    case .css(let selector): checkCSS(selector, at: site)
    case .this, .nextSibling, .previousSibling, .inherit: break
    }
  }

  private func checkCSS(_ selector: CSSSelector, at site: CallSite) {
    selector.check(at: site)
    let words = selector.value.split(whereSeparator: \.isWhitespace)
    if let first = words.first, let fix = htmxKeywords[String(first)] {
      site.fail(
        "HxSelector.css(\"\(selector.value)\") starts with htmx's keyword \(first): use \(fix)")
    }
    let id = selector.value.dropFirst()
    site.require(
      !(selector.value.hasPrefix("#") && words.count == 1
        && id.utf8.allSatisfy { $0 >= 0x80 || isCSSNameByte($0) }),
      "HxSelector.css(\"\(selector.value)\") names one id: use .id(\"\(id)\"), the ID the element's id takes"
    )
  }
}

/// The words htmx reads at the start of a selector as its own, and the case that writes each.
private let htmxKeywords: [String: String] = [
  "this": ".this", "closest": ".closest", "find": ".find", "next": ".next or .nextSibling",
  "previous": ".previous or .previousSibling", "inherit": ".inherit",
]

/// How the response is swapped in (hx-swap.html): the style and its modifiers.
public struct HxSwap: Sendable {
  let text: String

  public init(
    _ style: HxSwapStyle,
    transition: Bool? = nil,
    swapDelay: Duration? = nil,
    settleDelay: Duration? = nil,
    ignoreTitle: Bool? = nil,
    scroll: HxScroll? = nil,
    show: HxScroll? = nil,
    focusScroll: Bool? = nil,
    fileID: StaticString = #fileID,
    line: UInt = #line
  ) {
    let site = CallSite(fileID: fileID, line: line)
    for place in [scroll, show] {
      switch place {
      case .topOf(let selector), .bottomOf(let selector): selector.check(at: site)
      default: break
      }
    }
    var words = [style.rawValue]
    if let transition { words.append("transition:\(transition)") }
    if let swapDelay { words.append("swap:" + timing(swapDelay, at: site)) }
    if let settleDelay { words.append("settle:" + timing(settleDelay, at: site)) }
    if let ignoreTitle { words.append("ignoreTitle:\(ignoreTitle)") }
    if let scroll { words.append("scroll:" + scroll.text) }
    if let show { words.append("show:" + show.text) }
    if let focusScroll { words.append("focus-scroll:\(focusScroll)") }
    text = words.joined(separator: " ")
  }
}

/// hx-swap.html's swap styles; `none` is `noSwap` (decision 26).
public enum HxSwapStyle: String, Sendable {
  case innerHTML
  case outerHTML
  case textContent
  case beforebegin
  case afterbegin
  case beforeend
  case afterend
  case delete
  case noSwap = "none"
}

/// Where `scroll:` scrolls and `show:` shows (hx-swap.html): the top or bottom of the target, of another element, or
/// of the window; `noScroll` (`none`) turns off the `show:top` a boosted link or form has.
public enum HxScroll: Sendable {
  case top
  case bottom
  case topOf(CSSSelector)
  case bottomOf(CSSSelector)
  case windowTop
  case windowBottom
  case noScroll

  var text: String {
    switch self {
    case .top: "top"
    case .bottom: "bottom"
    case .topOf(let selector): selector.value + ":top"
    case .bottomOf(let selector): selector.value + ":bottom"
    case .windowTop: "window:top"
    case .windowBottom: "window:bottom"
    case .noScroll: "none"
    }
  }
}

/// One trigger of `hx-trigger` (hx-trigger.html): an event with its modifiers, a poll, or `raw`, written as given, for
/// an event filter (`click[ctrlKey]`, JavaScript htmx evaluates) and what the parameters lack (`intersect`'s options).
public struct HxTrigger: Sendable {
  let text: String
  /// The id its `from:` names, for the page check (decision 33).
  let ids: [ID]

  public init(
    _ event: HxEvent,
    once: Bool = false,
    changed: Bool = false,
    delay: Duration? = nil,
    throttle: Duration? = nil,
    from: HxTriggerSource? = nil,
    target: CSSSelector? = nil,
    consume: Bool = false,
    queue: HxQueue? = nil,
    fileID: StaticString = #fileID,
    line: UInt = #line
  ) {
    let site = CallSite(fileID: fileID, line: line)
    event.check(at: site)
    if case .element(let selector) = from { selector.check(at: site) }
    target?.check(at: site)
    var words = [event.name]
    if once { words.append("once") }
    if changed { words.append("changed") }
    if let delay { words.append("delay:" + timing(delay, at: site)) }
    if let throttle { words.append("throttle:" + timing(throttle, at: site)) }
    if let from { words.append("from:" + from.text) }
    if let target {
      words.append(
        "target:"
          + (target.value.contains(where: \.isWhitespace) ? "(\(target.value))" : target.value))
    }
    if consume { words.append("consume") }
    if let queue { words.append("queue:" + queue.rawValue) }
    text = words.joined(separator: " ")
    if case .element(let selector) = from { ids = selector.ids } else { ids = [] }
  }

  private init(text: String) {
    self.text = text
    ids = []
  }

  /// A poll: `every 2s`.
  public static func every(
    _ interval: Duration, fileID: StaticString = #fileID, line: UInt = #line
  ) -> HxTrigger {
    HxTrigger(text: "every " + timing(interval, at: CallSite(fileID: fileID, line: line)))
  }

  /// A trigger written as given (decision 27).
  public static func raw(_ text: String) -> HxTrigger {
    HxTrigger(text: text)
  }
}

/// An event `hx-trigger` listens for: the common DOM events, htmx's own (`load`, `revealed`, `intersect`), or another
/// by its name (`custom("item-saved")`, an event an `HX-Trigger` response header fires).
public enum HxEvent: Sendable {
  case click
  case dblclick
  case change
  case input
  case submit
  case keyup
  case keydown
  case focus
  case blur
  case mouseenter
  case mouseleave
  case load
  case revealed
  case intersect
  case custom(String)

  var name: String {
    switch self {
    case .click: "click"
    case .dblclick: "dblclick"
    case .change: "change"
    case .input: "input"
    case .submit: "submit"
    case .keyup: "keyup"
    case .keydown: "keydown"
    case .focus: "focus"
    case .blur: "blur"
    case .mouseenter: "mouseenter"
    case .mouseleave: "mouseleave"
    case .load: "load"
    case .revealed: "revealed"
    case .intersect: "intersect"
    case .custom(let name): name
    }
  }

  /// Traps on a custom event name htmx would split or read as a filter: the name is the bug.
  func check(at site: CallSite) {
    guard case .custom(let name) = self else { return }
    site.require(
      !name.isEmpty && !name.contains(where: { $0.isWhitespace || $0 == "," || $0 == "[" }),
      "HxEvent.custom(\"\(name)\"): an event name holds no whitespace, comma or \"[\"; a filter is HxTrigger.raw"
    )
  }
}

/// Where `from:` listens (hx-trigger.html): the document, the window, or an element.
public enum HxTriggerSource: Sendable {
  case document
  case window
  case element(HxSelector)

  var text: String {
    switch self {
    case .document: "document"
    case .window: "window"
    case .element(let selector): selector.text(parenthesized: true)
    }
  }
}

/// `queue:` (hx-trigger.html): which events wait while a request is in flight; `none` is `noQueue` (decision 26).
public enum HxQueue: String, Sendable {
  case first
  case last
  case all
  case noQueue = "none"
}

/// `hx-push-url` (hx-push-url.html): push the fetched URL, do not push one, or push this URL.
public enum HxPushURL: Sendable {
  case `true`
  case `false`
  case url(URLValue)

  var text: String {
    switch self {
    case .true: "true"
    case .false: "false"
    case .url(let url): url.value
    }
  }
}

/// `hx-params` (hx-params.html): which parameters a request submits; `none` is `noParams` (decision 26).
public enum HxParams: Sendable {
  case all
  case noParams
  case only([String])
  case not([String])

  var text: String {
    switch self {
    case .all: "*"
    case .noParams: "none"
    case .only(let names): names.joined(separator: ",")
    case .not(let names): "not " + names.joined(separator: ",")
    }
  }
}

/// `hx-sync` (hx-sync.html): the element whose requests this one is synchronized with, and the strategy.
public struct HxSync: Sendable {
  let element: HxSelector
  let strategy: HxSyncStrategy?

  public init(_ element: HxSelector, strategy: HxSyncStrategy? = nil) {
    self.element = element
    self.strategy = strategy
  }

  var text: String {
    element.text + (strategy.map { ":" + $0.rawValue } ?? "")
  }
}

/// hx-sync.html's strategies; `queue` with the request it keeps (`queueFirst` is `queue first`).
public enum HxSyncStrategy: String, Sendable {
  case drop
  case abort
  case replace
  case queue
  case queueFirst = "queue first"
  case queueLast = "queue last"
  case queueAll = "queue all"
}

/// htmx's timing declaration: whole milliseconds (`500ms`), whole seconds as seconds (`2s`).
private func timing(_ duration: Duration, at site: CallSite) -> String {
  let (seconds, attoseconds) = duration.components
  site.require(
    seconds >= 0 && attoseconds >= 0, "htmx timing \(duration): give a duration of zero or more")
  if attoseconds == 0 { return "\(seconds)s" }
  return "\(seconds * 1000 + attoseconds / 1_000_000_000_000_000)ms"
}

/// The object as JSON, its keys in order, so a value is never spliced into JSON by hand (`hx-vals`, `hx-headers`).
private func json(_ object: [String: String]) -> String {
  "{"
    + object.sorted { $0.key < $1.key }.map { jsonString($0.key) + ":" + jsonString($0.value) }
    .joined(separator: ",") + "}"
}

private func jsonString(_ text: String) -> String {
  var out = "\""
  for scalar in text.unicodeScalars {
    switch scalar {
    case "\"": out += "\\\""
    case "\\": out += "\\\\"
    case "\n": out += "\\n"
    case "\r": out += "\\r"
    case "\t": out += "\\t"
    case _ where scalar.value < 0x20:
      let hex = String(scalar.value, radix: 16)
      out += "\\u" + String(repeating: "0", count: 4 - hex.count) + hex
    default: out.unicodeScalars.append(scalar)
    }
  }
  return out + "\""
}

/// The id as a CSS identifier, escaped as `CSS.escape` does: a digit that starts it, or follows its leading hyphen,
/// as its code point; a lone hyphen, and every byte but letters, digits, `-`, `_` and non-ASCII, with a backslash.
func cssIdentifier(_ id: String) -> String {
  if id == "-" { return "\\-" }
  var out = ""
  let bytes = Array(id.utf8)
  for (index, scalar) in id.unicodeScalars.enumerated() {
    let value = scalar.value
    let isDigit = value >= 0x30 && value <= 0x39
    if isDigit && (index == 0 || index == 1 && bytes[0] == UInt8(ascii: "-")) {
      out += "\\" + String(value, radix: 16) + " "
    } else if value >= 0x80 || isDigit || (value < 0x80 && isCSSNameByte(UInt8(value))) {
      out.unicodeScalars.append(scalar)
    } else {
      out += "\\"
      out.unicodeScalars.append(scalar)
    }
  }
  return out
}

/// An ASCII letter, digit, `-` or `_`: what a CSS identifier holds unescaped.
private func isCSSNameByte(_ byte: UInt8) -> Bool {
  (byte >= 0x61 && byte <= 0x7A) || (byte >= 0x41 && byte <= 0x5A) || (byte >= 0x30 && byte <= 0x39)
    || byte == 0x2D || byte == 0x5F
}
