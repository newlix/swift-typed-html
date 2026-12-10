import Foundation
import Testing

// README.md's Swift block is ReadmeExample.swift, so the example compiles with the tests and its output is checked.

@Test func readmesExampleIsReadmeExampleSwift() throws {
  let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    .deletingLastPathComponent().path
  let readme = try String(contentsOfFile: root + "/README.md", encoding: .utf8)
  let example = try String(
    contentsOfFile: root + "/Tests/TypedHTMLTests/ReadmeExample.swift", encoding: .utf8)
  let block = readme.components(separatedBy: "```swift\n").dropFirst().first?.components(
    separatedBy: "```"
  ).first
  #expect(block == example)
}

@Test func readmesExampleWritesTheFormItShows() {
  #expect(
    html
      == #"<form action="/subscribe" method="post"><p><label for="email">Email</label>"#
      + #"<input name="email" required type="email" id="email"></p><p>Read the <a href="/privacy">privacy note</a>"#
      + #" first.</p><button type="submit">Subscribe</button></form>"#)
}
