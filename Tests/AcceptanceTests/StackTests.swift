import Foundation
import Testing
import TypedHTML

// Decision 31. Each test makes its thread with the stack it names: a test's own thread has 512 KB on macOS and 8 MB
// under glibc, not musl's 128 KB a site deploys with.

/// musl's default thread stack (musl 1.2.5 of the Static Linux SDK 0.1.0, decision 31).
let muslThreadStack = 131_072

/// nil when the thread ended without a result.
func onThread<Result: Sendable>(stackSize: Int, _ body: @escaping @Sendable () -> Result) -> Result?
{
  let finished = DispatchSemaphore(value: 0)
  let box = ResultBox<Result>()
  let thread = Thread {
    box.value = body()
    finished.signal()
  }
  thread.stackSize = stackSize
  thread.start()
  finished.wait()
  return box.value
}

/// Unchecked: written before the semaphore is signalled, read after it is waited on.
private final class ResultBox<Value>: @unchecked Sendable {
  var value: Value?
}

private let nestedLine: UInt = #line

private func nested(_ depth: Int) -> any Flow {
  var node: any Flow = "leaf"
  for _ in 0..<depth {
    node = Div(children: [node], line: nestedLine)
  }
  return node
}

@Test func theLargePagesRenderAndCheckOnMuslsThreadStack() throws {
  let got = try #require(
    onThread(stackSize: muslThreadStack) {
      [largePage(), structuredPage(), interactivePage()].map {
        [$0.render()] + $0.check().map(\.description)
      }
    }, "the thread's result")
  let want = [largePage(), structuredPage(), interactivePage()].map { [$0.render()] }
  #expect(got == want)
}

/// Freeing is what still recurses: a tree at the nesting cap is built, rendered, checked and freed there.
@Test func aTreeAtTheNestingCapIsBuiltRenderedCheckedAndFreedOnMuslsThreadStack() throws {
  let (rendered, refusals) = try #require(
    onThread(stackSize: muslThreadStack) {
      let tree = nested(128)
      return (tree.render(), tree.check().map(\.description))
    }, "the thread's result")
  #expect(
    rendered == String(repeating: "<div>", count: 128) + "leaf"
      + String(repeating: "</div>", count: 128))
  #expect(refusals == [])
}

@Test func aTreeOneLevelPastTheCapTraps() async {
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = nested(129).render()
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(
    stderr.contains(
      "nested deeper than 128 elements and parts at div (AcceptanceTests/StackTests.swift:"),
    "stderr: \(stderr)")
  #expect(stderr.contains("build the deep levels as a list of siblings"), "stderr: \(stderr)")
}

private struct Comments: FlowPart {
  var content: [any Flow] {
    [Div(children: [Comments()])]
  }
}

@Test(arguments: ["render", "check"])
func aPartThatContainsItselfTraps(walk: String) async {
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) { [walk = walk as String] in
    let page = Main(children: [Comments()])
    _ = walk == "render" ? page.render() : page.check().description
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(
    stderr.contains("Comments contains itself; give its content a case that holds no Comments"),
    "stderr: \(stderr)")
  #expect(stderr.contains("main (AcceptanceTests/StackTests.swift:"), "stderr: \(stderr)")
}

private struct Replies: FlowPart {
  var content: [any Flow] {
    [Replies()]
  }
}

@Test func aPartWhoseContentIsItselfTraps() async {
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Replies().render()
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(
    stderr.contains(
      "at Replies > Replies > Replies > … > Replies > Replies > Replies > Replies: Replies contains itself"
    ),
    "stderr: \(stderr)")
}

private struct Topic: FlowPart {
  var content: [any Flow] {
    [Article(children: [Reply()])]
  }
}

private struct Reply: FlowPart {
  var content: [any Flow] {
    [P(children: ["Re"]), Topic()]
  }
}

@Test func twoPartsThatContainEachOtherTrapNamingBoth() async {
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Topic().render()
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(
    stderr.contains(
      "Topic and Reply contain each other; give one's content a case that holds none of them"),
    "stderr: \(stderr)")
}

private let deepestLine: UInt = #line

/// A node of a site's own renders what the check cannot see, so the render traps without the check's path.
private struct Opaque: Flow {
  func render(into writer: inout HTMLWriter) {
    // Below the test's Div: levels 2 to 128, then the one past the cap.
    var node: any Flow = Div(children: ["leaf"], line: deepestLine)
    for _ in 0..<127 {
      node = Div(children: [node], line: nestedLine)
    }
    node.render(into: &writer)
  }
}

@Test func aDeepTreeTheCheckCannotSeeTrapsInRenderAtItsLine() async {
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Div(children: [Opaque()]).render()
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(
    stderr.contains(
      "nested deeper than 128 elements and parts: a page nests tens of elements: build the deep levels as a list of siblings"
    ), "stderr: \(stderr)")
  #expect(stderr.contains("AcceptanceTests/StackTests.swift:\(deepestLine)"), "stderr: \(stderr)")
}

/// The check counts an element as it enters it, the render one whose end tag waits on its children: an empty
/// element at level 129 is refused by the check alone.
@Test func anEmptyElementPastTheCapIsRefusedByTheCheckAlone() async {
  var tree: any Flow = Br()
  for _ in 0..<128 {
    tree = Div(children: [tree])
  }
  #expect(tree.render().contains("<div><br></div>"))
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    var tree: any Flow = Br()
    for _ in 0..<128 {
      tree = Div(children: [tree])
    }
    _ = tree.check()
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(stderr.contains("> div (AcceptanceTests/StackTests.swift:"), "stderr: \(stderr)")
  #expect(stderr.contains("> br (AcceptanceTests/StackTests.swift:"), "stderr: \(stderr)")
}

private struct Shell: FlowPart {
  let inner: any Flow

  var content: [any Flow] {
    [inner]
  }
}

@Test func aPartMetTwiceOnADeepPathIsNamedAsContainingItself() async {
  let result = await #expect(
    processExitsWith: .failure, observing: [\.standardErrorContent]
  ) {
    _ = Shell(inner: Shell(inner: nested(130))).render()
  }
  let stderr = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
  #expect(
    stderr.contains("Shell contains itself; give its content a case that holds no Shell"),
    "stderr: \(stderr)")
}
