internal import AttributeRules

/// htmx 2.0.11, pinned in spec/htmx/ (decision 27). What `Hx` lacks (`hx-ext`, `hx-inherit`) goes through
/// `attributes:`.
public struct Hx: Sendable {
  let storage: Storage

  /// Traps on a selector htmx would read otherwise: `.inherit` in `target` or `sync`, `.this` among several
  /// `disabledElt` (hx-disabled-elt.html: "except for this"), a `.css` that is one id or starts with htmx's keyword.
  public init(
    request: HxRequest? = nil,
    target: HxSelector? = nil,
    swap: HxSwap? = nil,
    trigger: [HxTrigger] = [],
    select: CSSSelector? = nil,
    vals: [String: String] = [:],
    confirm: Words? = nil,
    indicator: [HxSelector] = [],
    pushURL: HxPushURL? = nil,
    boost: Bool? = nil,
    disabledElt: [HxSelector] = [],
    include: [HxSelector] = [],
    params: HxParams? = nil,
    headers: [String: String] = [:],
    sync: HxSync? = nil,
    swapOOB: HxSwapOOB? = nil,
    disinherit: HxDisinherit? = nil,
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
    params?.check(at: site)
    swapOOB?.check(at: site)
    confirm?.check(at: CallSite(fileID: fileID, line: line, naming: "Hx confirm"))
    disinherit?.check(at: site)
    storage = Storage(
      request: request,
      target: target,
      swap: swap,
      trigger: trigger,
      select: select,
      vals: vals,
      confirm: confirm?.text,
      indicator: indicator,
      pushURL: pushURL,
      boost: boost,
      disabledElt: disabledElt,
      include: include,
      params: params,
      headers: headers,
      sync: sync,
      swapOOB: swapOOB,
      disinherit: disinherit)
  }

  /// Decision 51: this `Hx` asking `question` before its request, for a kit's part that holds the question. Traps
  /// at `fileID` and `line` (the site's, which the part passes on) on words that are empty or whitespace, and on an
  /// `Hx` that already asks.
  public func confirming(
    _ question: Words, fileID: StaticString = #fileID, line: UInt = #line
  ) -> Hx {
    let site = CallSite(fileID: fileID, line: line)
    question.check(at: site)
    if let asked = storage.confirm {
      site.fail(
        "Hx confirming(\(question.text.debugDescription)): this Hx already asks \(asked.debugDescription): give the question once, and leave confirm: out of the Hx"
      )
    }
    return Hx(storage: storage.confirming(question.text))
  }

  private init(storage: Storage) {
    self.storage = storage
  }

  /// Decision 49: an element swapped out of band by its own id has one. `element` is the type's name.
  func checkSwapOOB(id: ID?, element: StaticString, at site: CallSite) {
    guard id == nil, let swapOOB = storage.swapOOB, let spelling = swapOOB.spellingByOwnID else {
      return
    }
    site.fail(
      "\(element)'s hx gives swapOOB: \(spelling) with no id: htmx swaps it for the element of the same id, and swaps nothing without one: give \(element) its id:, or name the element to swap with .bySelector"
    )
  }

  func render<Writer: AttributeWriter & ~Copyable>(into writer: inout Writer) {
    storage.render(into: &writer)
  }

  /// Decision 31.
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
    let swapOOB: HxSwapOOB?
    let disinherit: HxDisinherit?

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
      sync: HxSync?,
      swapOOB: HxSwapOOB?,
      disinherit: HxDisinherit?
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
      self.swapOOB = swapOOB
      self.disinherit = disinherit
    }

    func confirming(_ question: String) -> Storage {
      Storage(
        request: request,
        target: target,
        swap: swap,
        trigger: trigger,
        select: select,
        vals: vals,
        confirm: question,
        indicator: indicator,
        pushURL: pushURL,
        boost: boost,
        disabledElt: disabledElt,
        include: include,
        params: params,
        headers: headers,
        sync: sync,
        swapOOB: swapOOB,
        disinherit: disinherit)
    }

    func render<Writer: AttributeWriter & ~Copyable>(into writer: inout Writer) {
      request?.render(into: &writer)
      writer.attribute(HxAttribute.target.name, target?.text)
      writer.namedIDs(HxAttribute.target.name, target.map { $0.ids } ?? [])
      writer.attribute(HxAttribute.swap.name, swap?.text)
      writer.attribute(
        HxAttribute.trigger.name,
        trigger.isEmpty ? nil : trigger.map(\.text).joined(separator: ", "))
      writer.namedIDs(HxAttribute.trigger.name, trigger.flatMap(\.ids))
      writer.attribute(HxAttribute.select.name, select?.value)
      writer.attribute(HxAttribute.vals.name, vals.isEmpty ? nil : json(vals))
      writer.attribute(HxAttribute.confirm.name, confirm)
      writer.attribute(HxAttribute.indicator.name, commaSeparated(indicator))
      writer.namedIDs(HxAttribute.indicator.name, indicator.flatMap(\.ids))
      writer.attribute(HxAttribute.pushURL.name, pushURL?.text)
      writer.keywordPair(HxAttribute.boost.name, boost, on: "true", off: "false")
      writer.attribute(HxAttribute.disabledElt.name, commaSeparated(disabledElt))
      writer.namedIDs(HxAttribute.disabledElt.name, disabledElt.flatMap(\.ids))
      writer.attribute(HxAttribute.include.name, commaSeparated(include))
      writer.namedIDs(HxAttribute.include.name, include.flatMap(\.ids))
      writer.attribute(HxAttribute.params.name, params?.text)
      writer.attribute(HxAttribute.headers.name, headers.isEmpty ? nil : json(headers))
      writer.attribute(HxAttribute.sync.name, sync?.text)
      writer.namedIDs(HxAttribute.sync.name, sync.map { $0.element.ids } ?? [])
      writer.attribute(HxAttribute.swapOOB.name, swapOOB?.text)
      writer.attribute(HxAttribute.disinherit.name, disinherit?.text)
    }

    private func commaSeparated(_ selectors: [HxSelector]) -> String? {
      selectors.isEmpty ? nil : selectors.map(\.text).joined(separator: ", ")
    }
  }
}

public enum HxRequest: Sendable {
  case get(URLValue)
  case post(URLValue)
  case put(URLValue)
  case patch(URLValue)
  case delete(URLValue)

  func render<Writer: AttributeWriter & ~Copyable>(into writer: inout Writer) {
    switch self {
    case .get(let url): writer.url(HxAttribute.get.name, url)
    case .post(let url): writer.url(HxAttribute.post.name, url)
    case .put(let url): writer.url(HxAttribute.put.name, url)
    case .patch(let url): writer.url(HxAttribute.patch.name, url)
    case .delete(let url): writer.url(HxAttribute.delete.name, url)
    }
  }
}

public struct CSSSelector: Hashable, Sendable, ExpressibleByStringInterpolation {
  let value: String

  @_disfavoredOverload
  public init(stringLiteral value: String) {
    self.value = value
  }

  /// Decision 50.
  @available(
    *, unavailable,
    message: "a CSSSelector is a literal: write \"\\(text)\" for a selector made at run time"
  )
  public init(_ text: String) {
    value = text
  }

  /// Decision 50.
  @available(
    *, deprecated,
    message: "a CSSSelector is a literal: write \"\\(text)\" for a selector made at run time"
  )
  public init(stringLiteral text: some StringProtocol) {
    value = String(text)
  }

  func check(at site: CallSite) {
    site.require(
      !value.allSatisfy(\.isWhitespace), "CSSSelector \"\(value)\": give the selector, as in \"tr\""
    )
  }

  public init(stringInterpolation: DefaultStringInterpolation) {
    value = String(stringInterpolation: stringInterpolation)
  }

  /// The id of a selector that is `#id` alone: an element an `ID` names (decision 6).
  var loneID: Substring? {
    let id = value.dropFirst()
    let isOneID =
      value.hasPrefix("#") && !value.contains(where: \.isWhitespace)
      && id.utf8.allSatisfy { $0 >= 0x80 || isCSSNameByte($0) }
    return isOneID ? id : nil
  }

  /// As a trigger modifier's value, parenthesized where it holds whitespace (hx-trigger.html: "from:(form input) or
  /// from:closest (form input)").
  var modifierText: String {
    value.contains(where: \.isWhitespace) ? "(\(value))" : value
  }
}

/// htmx's extended CSS selector.
public enum HxSelector: Hashable, Sendable {
  case this
  case id(ID)
  case css(CSSSelector)
  case closest(CSSSelector)
  case find(CSSSelector)
  case next(CSSSelector)
  case previous(CSSSelector)
  /// htmx's bare `next`: Swift allows no `case next` beside `case next(_:)`.
  case nextSibling
  case previousSibling
  /// Merged with the list it stands in.
  case inherit

  var text: String { text(parenthesized: false) }

  var ids: [ID] {
    if case .id(let id) = self { [id] } else { [] }
  }

  /// `parenthesized`: as a trigger modifier's value, each selector its `modifierText`.
  func text(parenthesized: Bool) -> String {
    func css(_ selector: CSSSelector) -> String {
      parenthesized ? selector.modifierText : selector.value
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
    if let id = selector.loneID {
      site.fail(
        "HxSelector.css(\"\(selector.value)\") names one id: use .id(\"\(id)\"), the ID the element's id takes"
      )
    }
  }
}

private let htmxKeywords: [String: String] = [
  "this": ".this", "closest": ".closest", "find": ".find", "next": ".next or .nextSibling",
  "previous": ".previous or .previousSibling", "inherit": ".inherit",
]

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

/// `none` is `noSwap` (decision 26).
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

/// `none` is `noScroll` (decision 26); it turns off the `show:top` a boosted link or form has.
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

public struct HxTrigger: Sendable {
  let text: String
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
    if let target { words.append("target:" + target.modifierText) }
    if consume { words.append("consume") }
    if let queue { words.append("queue:" + queue.rawValue) }
    text = words.joined(separator: " ")
    if case .element(let selector) = from { ids = selector.ids } else { ids = [] }
  }

  private init(text: String) {
    self.text = text
    ids = []
  }

  public static func every(
    _ interval: Duration, fileID: StaticString = #fileID, line: UInt = #line
  ) -> HxTrigger {
    let site = CallSite(fileID: fileID, line: line)
    site.require(
      interval != .zero,
      "HxTrigger.every(\(interval)) polls with no gap between requests: give it an interval of 1 ms or more"
    )
    return HxTrigger(text: "every " + timing(interval, at: site))
  }

  /// For an event filter (`click[ctrlKey]`) and what the parameters lack (`intersect`'s options).
  public static func raw(_ text: String) -> HxTrigger {
    HxTrigger(text: text)
  }
}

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

  func check(at site: CallSite) {
    guard case .custom(let name) = self else { return }
    site.require(
      !name.isEmpty && !name.contains(where: { $0.isWhitespace || $0 == "," || $0 == "[" }),
      "HxEvent.custom(\"\(name)\"): an event name holds no whitespace, comma or \"[\"; a filter is HxTrigger.raw"
    )
  }
}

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

/// `none` is `noQueue` (decision 26).
public enum HxQueue: String, Sendable {
  case first
  case last
  case all
  case noQueue = "none"
}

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

/// `none` is `noParams` (decision 26).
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

  func check(at site: CallSite) {
    switch self {
    case .only(let names):
      site.require(!names.isEmpty, "Hx params: .only([]) includes no parameter: use .noParams")
    case .not(let names):
      site.require(!names.isEmpty, "Hx params: .not([]) excludes no parameter: use .all")
    case .all, .noParams: break
    }
  }
}

/// hx-swap-oob.html: `true`, a swap style, or a swap style and the selector of what to swap (decision 49).
public enum HxSwapOOB: Sendable {
  /// `true`: replaces the element of this element's id.
  case replace
  /// Swaps this element's children, by the style, at the element of this element's id.
  case byID(HxSwapStyle)
  /// Swaps this element's children (itself for `.outerHTML`), by the style, at every element the selector matches.
  case bySelector(HxSwapStyle, CSSSelector)

  var text: String {
    switch self {
    case .replace: "true"
    case .byID(let style): style.rawValue
    case .bySelector(let style, let selector): style.rawValue + ":" + selector.value
    }
  }

  /// As the site wrote it, when it names the element by this element's id.
  var spellingByOwnID: String? {
    switch self {
    case .replace: ".replace"
    case .byID(let style): ".byID(.\(style))"
    case .bySelector: nil
    }
  }

  func check(at site: CallSite) {
    switch self {
    case .byID(.outerHTML):
      site.fail("Hx swapOOB: .byID(.outerHTML) is htmx's true: write .replace")
    case .bySelector(let style, let selector):
      selector.check(at: site)
      if let id = selector.loneID {
        site.fail(
          "Hx swapOOB: .bySelector(.\(style), \"\(selector.value)\") names one id: give this element id: \"\(id)\", the ID that element's id takes, and write "
            + (style == .outerHTML ? ".replace" : ".byID(.\(style))"))
      }
    case .replace, .byID: break
    }
  }
}

/// hx-disinherit.html: `*` or the attributes this element's descendants do not inherit (decision 49).
public enum HxDisinherit: Sendable {
  case all
  case only([HxInherited])

  var text: String {
    switch self {
    case .all: "*"
    case .only(let attributes): attributes.map(\.attribute.name.description).joined(separator: " ")
    }
  }

  func check(at site: CallSite) {
    if case .only(let attributes) = self {
      site.require(
        !attributes.isEmpty, "Hx disinherit: .only([]) disinherits nothing: leave disinherit out")
    }
  }
}

/// The attributes `Hx` writes whose pinned page says "is inherited".
public enum HxInherited: Sendable {
  case target
  case swap
  case select
  case vals
  case confirm
  case indicator
  case pushURL
  case boost
  case disabledElt
  case include
  case params
  case headers
  case sync

  var attribute: HxAttribute {
    switch self {
    case .target: .target
    case .swap: .swap
    case .select: .select
    case .vals: .vals
    case .confirm: .confirm
    case .indicator: .indicator
    case .pushURL: .pushURL
    case .boost: .boost
    case .disabledElt: .disabledElt
    case .include: .include
    case .params: .params
    case .headers: .headers
    case .sync: .sync
    }
  }
}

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

public enum HxSyncStrategy: String, Sendable {
  case drop
  case abort
  case replace
  case queue
  case queueFirst = "queue first"
  case queueLast = "queue last"
  case queueAll = "queue all"
}

private func timing(_ duration: Duration, at site: CallSite) -> String {
  let (seconds, attoseconds) = duration.components
  site.require(
    seconds >= 0 && attoseconds >= 0, "htmx timing \(duration): give a duration of zero or more")
  site.require(
    attoseconds % 1_000_000_000_000_000 == 0,
    "htmx timing \(duration): htmx reads whole milliseconds; give a multiple of 1 ms")
  // A browser converts a timer's delay to a 32-bit integer of milliseconds, so a longer one wraps and fires at once;
  // the seconds are bounded first, so the milliseconds cannot overflow.
  let milliseconds =
    seconds < 2_147_484 ? seconds * 1000 + attoseconds / 1_000_000_000_000_000 : .max
  site.require(
    milliseconds <= 2_147_483_647,
    "htmx timing \(duration): a browser's timer waits at most 2147483647 ms (about 24.8 days); give a shorter duration"
  )
  if attoseconds == 0 { return "\(seconds)s" }
  return "\(milliseconds)ms"
}

/// Keys sorted, so a page writes the same bytes (decision 35).
private func json(_ fields: [String: String]) -> String {
  "{"
    + fields.sorted { $0.key < $1.key }.map { jsonString($0.key) + ":" + jsonString($0.value) }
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

/// CSSOM's `CSS.escape`.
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

private func isCSSNameByte(_ byte: UInt8) -> Bool {
  isASCIIAlphanumeric(byte) || byte == 0x2D || byte == 0x5F
}
