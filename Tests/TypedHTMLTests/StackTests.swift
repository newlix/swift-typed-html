import Foundation
import Testing
import TypedHTML

// Decision 31. Each test makes its thread with the stack it names: a test's own thread has 512 KB on macOS and 8 MB
// under glibc, not musl's 128 KB a site deploys with.

/// musl's default thread stack (musl 1.2.5 of the Static Linux SDK 0.1.0, decision 31).
let muslThreadStack = 131_072
/// macOS's default thread stack (decision 31).
let darwinThreadStack = 524_288

func onThread<Result: Sendable>(stackSize: Int, _ body: @escaping @Sendable () -> Result) -> Result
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
  guard let value = box.value else { preconditionFailure("the thread ended without a result") }
  return value
}

/// Unchecked: written before the semaphore is signalled, read after it is waited on.
private final class ResultBox<Value>: @unchecked Sendable {
  var value: Value?
}

private func nested(_ depth: Int) -> any Flow {
  var node: any Flow = "leaf"
  for _ in 0..<depth {
    node = Div(children: [node])
  }
  return node
}

@Test func theLargePagesRenderAndCheckOnMuslsThreadStack() {
  let got = onThread(stackSize: muslThreadStack) {
    [largePage(), structuredPage(), interactivePage()].map {
      [$0.render()] + $0.check().map(\.description)
    }
  }
  let want = [largePage(), structuredPage(), interactivePage()].map { [$0.render()] }
  #expect(got == want)
}

/// Render and the page check recurse once per element. Measured in debug on a 128 KB thread (Swift 6.4.2,
/// 2026-12-10): render held 250 levels on macOS and 200 under glibc, the check 100 and 75 (decision 31).
@Test func nestedElementsRenderAndCheckOnMuslsThreadStack() {
  let rendered = onThread(stackSize: muslThreadStack) { nested(150).render() }
  #expect(rendered.hasPrefix(String(repeating: "<div>", count: 150) + "leaf"))
  let refusals = onThread(stackSize: muslThreadStack) { nested(60).check().map(\.description) }
  #expect(refusals == [])
}

@Test func twoHundredNestedElementsRenderAndCheckOnDarwinsThreadStack() {
  let rendered = onThread(stackSize: darwinThreadStack) { nested(200).render() }
  #expect(rendered.hasPrefix(String(repeating: "<div>", count: 200) + "leaf"))
  #expect(rendered.hasSuffix("leaf" + String(repeating: "</div>", count: 200)))
  let refusals = onThread(stackSize: darwinThreadStack) { nested(200).check().map(\.description) }
  #expect(refusals == [])
}
