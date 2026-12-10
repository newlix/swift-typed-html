# TypedHTML

Agents write TypedHTML entirely; it is fully optimized for agent vibe coding, debugging, and RSI (recursive
self-improvement).

TypedHTML writes HTML from Swift values, typed so that markup the HTML specification refuses does not compile:
a `div` inside a `p`, a string where an enumerated attribute's value belongs, a reference to an id spelled apart from
the id. It needs Swift 6.2 and the standard library alone, on macOS and Linux.

```swift
import TypedHTML

struct Greeting: PhrasingPart {
    let name: String
    var content: [Text] { [Text("Hello, "), Text(name)] }
}

let html = Greeting(name: "<Ann>").render()  // Hello, &lt;Ann&gt;
```

The elements are not generated yet (`DESIGN.md`, "Built so far").

`DESIGN.md` holds the decisions and their reasons.
