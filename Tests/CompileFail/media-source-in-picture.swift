// error: cannot convert value of type '[MediaSource]' to expected argument type '[ImageSource]'
import TypedHTML

let photo = Picture(
  sources: [MediaSource(src: "/clip.mp4")], img: Img(alt: .decorative, src: "/a.png"))
