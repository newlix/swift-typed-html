import Testing
import TypedHTML

// Decision 48: a kit checks a value under its own parameter's name, at the line it passes on.

@Test func blankWordsAKitChecksTrapNamingItsParameter() async {
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    let skipLabel: Words = ""
    skipLabel.check(named: "GlobalNav skipLabel", fileID: "Pages/Home.swift", line: 12)
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(
    stderr.contains("Pages/Home.swift:12: ")
      && stderr.contains("GlobalNav skipLabel: Words \"\" are empty or whitespace: "),
    "stderr: \(stderr)")
}

@Test func anIDAKitChecksTrapsNamingItsParameter() async {
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    let id: ID = "two words"
    id.check(named: "Field id", fileID: "Pages/Home.swift", line: 12)
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(
    stderr.contains("Pages/Home.swift:12: ") && stderr.contains("Field id: ID \"two words\""),
    "stderr: \(stderr)")
}

@Test func aClassAKitChecksTrapsNamingItsParameter() async {
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    let wide: Class = "a b"
    wide.check(named: "Card class", fileID: "Pages/Home.swift", line: 12)
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(
    stderr.contains("Pages/Home.swift:12: ") && stderr.contains("Card class: Class \"a b\""),
    "stderr: \(stderr)")
}

@Test func aFormNameAKitChecksTrapsNamingItsParameter() async {
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    let name: FormName = ""
    name.check(named: "Field name", fileID: "Pages/Home.swift", line: 12)
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(
    stderr.contains("Pages/Home.swift:12: ") && stderr.contains("Field name: FormName \"\""),
    "stderr: \(stderr)")
}

@Test func aLanguageTagAKitChecksTrapsNamingItsParameter() async {
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    let language: LanguageTag = "en_US"
    language.check(named: "Page language", fileID: "Pages/Home.swift", line: 12)
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(
    stderr.contains("Pages/Home.swift:12: ")
      && stderr.contains("Page language: LanguageTag \"en_US\""),
    "stderr: \(stderr)")
}

@Test func valuesAKitChecksThatHoldPass() {
  let words: Words = "Skip to content"
  let id: ID = "main"
  let wide: Class = "wide"
  let name: FormName = "email"
  let language: LanguageTag = "zh-Hant-TW"
  words.check(named: "GlobalNav skipLabel")
  id.check(named: "Field id")
  wide.check(named: "Card class")
  name.check(named: "Field name")
  language.check(named: "Page language")
}
