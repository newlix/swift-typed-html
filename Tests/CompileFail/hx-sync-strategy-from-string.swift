// error: an HxSyncStrategy is a case, as .drop, .abort or .replace
import TypedHTML

let hx = Hx(request: .get("/more"), sync: HxSync(.this, strategy: "drop"))
