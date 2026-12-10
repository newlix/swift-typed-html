import Foundation
import Testing
import TypedHTML

// Decision 31. Each test makes its thread with the stack it names: a test's own thread has 512 KB on macOS and 8 MB
// under glibc, not musl's 128 KB a site deploys with.

/// musl's default thread stack (musl 1.2.5 of the Static Linux SDK 0.1.0, decision 31).
let muslThreadStack = 131_072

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

/// A global, built on first use and never freed: freeing a node frees its children inside its own release, so a tree
/// that deep is freed only on a large stack (decision 31).
private let tenThousandLevels = nested(10_000)

@Test func theLargePagesRenderAndCheckOnMuslsThreadStack() {
  let got = onThread(stackSize: muslThreadStack) {
    [largePage(), structuredPage(), interactivePage()].map {
      [$0.render()] + $0.check().map(\.description)
    }
  }
  let want = [largePage(), structuredPage(), interactivePage()].map { [$0.render()] }
  #expect(got == want)
}

@Test func tenThousandNestedElementsRenderAndCheckOnMuslsThreadStack() {
  let (rendered, refusals) = onThread(stackSize: muslThreadStack) {
    (tenThousandLevels.render(), tenThousandLevels.check().map(\.description))
  }
  #expect(
    rendered == String(repeating: "<div>", count: 10_000) + "leaf"
      + String(repeating: "</div>", count: 10_000))
  #expect(refusals == [])
}

/// Freeing is what still recurses (decision 31): 200 levels were freed in debug on a 128 KB thread and 400 were not.
@Test func aTreeOneHundredFiftyDeepIsBuiltAndFreedOnMuslsThreadStack() {
  let rendered = onThread(stackSize: muslThreadStack) { () -> Int in
    let tree = nested(150)
    return tree.render().count + tree.check().count
  }
  #expect(rendered == 150 * "<div></div>".count + "leaf".count)
}
