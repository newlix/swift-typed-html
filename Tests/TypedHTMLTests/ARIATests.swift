import Testing
import TypedHTML

@Test func ariaIsWrittenAfterRoleInTheSpecificationsOrder() {
  let menu: ID = "menu"
  let hint: ID = "hint"
  #expect(
    Button(
      type: .button,
      aria: ARIA(controls: [menu], describedby: [hint], expanded: false, haspopup: .menu),
      children: [Text("Menu")]
    ).render()
      == #"<button type="button" aria-controls="menu" aria-describedby="hint" aria-expanded="false" aria-haspopup="menu">Menu</button>"#
  )
}

@Test func aRoleIsWrittenAsItsKeyword() {
  #expect(
    Div(role: .tablist, aria: ARIA(label: "Plans"), children: []).render()
      == #"<div role="tablist" aria-label="Plans"></div>"#)
}

@Test func aTrueFalseStateWritesOnlyTrue() {
  #expect(
    Div(aria: ARIA(busy: true, modal: false), children: []).render()
      == #"<div aria-busy="true"></div>"#)
}

@Test func aTristateWritesItsKeyword() {
  #expect(
    Div(role: .checkbox, aria: ARIA(checked: .mixed), children: []).render()
      == #"<div role="checkbox" aria-checked="mixed"></div>"#)
}

@Test func theCurrentPageAndALiveRegionAreKeywords() {
  #expect(
    A(href: "/", aria: ARIA(current: .page), children: [Text("Home")]).render()
      == #"<a href="/" aria-current="page">Home</a>"#)
  #expect(
    P(aria: ARIA(live: .polite, relevant: [.additions, .text]), children: []).render()
      == #"<p aria-live="polite" aria-relevant="additions text"></p>"#)
}

@Test func anEmptyIDAReferenceNamesTrapsAtTheARIA() async {
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = ARIA(describedby: [""])
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("TypedHTMLTests/ARIATests.swift:45: "), "stderr: \(stderr)")
  #expect(stderr.contains("an id is one token"), "stderr: \(stderr)")
}

@Test func aPartsARIAJoinedWithThePagesWritesBothInTheSpecificationsOrder() {
  let help: ID = "email-help"
  let page = ARIA(autocomplete: .list, busy: false, controls: [], label: "Email")
  let aria = ARIA(describedby: [help], invalid: .true).joined(with: page)
  #expect(
    Input(type: .email, aria: aria).render()
      == #"<input type="email" aria-autocomplete="list" aria-describedby="email-help" aria-invalid="true" aria-label="Email">"#
  )
}

@Test func anARIAJoinedWithNoneIsItself() {
  #expect(
    Div(aria: ARIA(hidden: true).joined(with: nil), children: []).render()
      == #"<div aria-hidden="true"></div>"#)
}

@Test func aPropertyBothARIAValuesSetTrapsAtTheJoin() async {
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = ARIA(describedby: ["email-help"]).joined(with: ARIA(describedby: ["note"]))
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("TypedHTMLTests/ARIATests.swift:72: "), "stderr: \(stderr)")
  #expect(
    stderr.contains(
      "aria-describedby is set by both ARIA values joined: leave it out of one (a part writes its own; the page's ARIA leaves it out)"
    ), "stderr: \(stderr)")
}
