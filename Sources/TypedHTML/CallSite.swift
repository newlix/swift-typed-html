/// Where a value was written: the caller's `#fileID` and `#line`, which every element, `ARIA`, `Hx` and their parts
/// take as their last parameters (decision 32). An element keeps it, so the page check names the line a refusal is
/// about; a trap passes it to `precondition`, which prints `<fileID>:<line>: Precondition failed: <message>`, so the
/// trap's line starts with the caller's place and a crash report points at it (the message does not repeat it).
struct CallSite: Sendable, CustomStringConvertible {
  let fileID: StaticString
  let line: UInt

  var description: String {
    "\(fileID):\(line)"
  }

  /// Traps with the message after this call site when `condition` is false: the caller's value is the bug.
  func require(_ condition: Bool, _ message: @autoclosure () -> String) {
    precondition(condition, message(), file: fileID, line: line)
  }

  func fail(_ message: String) -> Never {
    preconditionFailure(message, file: fileID, line: line)
  }
}
