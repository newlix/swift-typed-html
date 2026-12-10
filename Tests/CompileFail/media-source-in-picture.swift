// error: Picture takes sources: [ImageSource], each ImageSource(srcset: "…")
import TypedHTML

let photo = Picture(
  sources: [MediaSource(src: "/clip.mp4")], img: Img(alt: .decorative, src: "/a.png"))
