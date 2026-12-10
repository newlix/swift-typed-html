// error: cannot find 'InlineScript' in scope
import TypedHTML

let setup = InlineScript(
  reason: "theme before paint", source: "document.documentElement.dataset.theme = 'dark'")
