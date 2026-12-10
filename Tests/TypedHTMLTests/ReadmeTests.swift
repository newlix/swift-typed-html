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

@Test func readmesExampleWritesThePageItShows() {
  #expect(
    html
      == #"<!DOCTYPE html><html lang="en"><head><meta charset="utf-8"><title>Subscribe</title></head><body>"#
      + #"<ul><li>One letter a month</li><li>No tracking</li></ul><form action="/subscribe" method="post">"#
      + #"<p><label for="email">Email</label><input name="email" required type="email" id="email"></p>"#
      + #"<p>Read the <a href="/privacy">privacy note</a> first.</p><button type="submit">Subscribe</button>"#
      + #"</form></body></html>"#)
}
