// error: Alt.text takes Words, not a String: write .text("\(text)") for a String known never to be empty
import TypedHTML

let caption = "A chart"
let chart = Img(alt: .text(caption), src: "/chart.png")
