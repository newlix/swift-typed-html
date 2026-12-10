/// Decision 32. A trap passes it to `precondition` as file and line, so a message does not repeat it.
struct CallSite: Sendable, CustomStringConvertible {
  let fileID: StaticString
  let line: UInt

  var description: String {
    "\(fileID):\(line)"
  }

  func require(_ condition: Bool, _ message: @autoclosure () -> String) {
    precondition(condition, message(), file: fileID, line: line)
  }

  func fail(_ message: String) -> Never {
    preconditionFailure(message, file: fileID, line: line)
  }
}
