// error: a MediaResource is .src("…"), or .sources([MediaSource(src: "…")]) for several formats
import TypedHTML

let clip = Video(resource: [MediaSource(src: "/a.mp4")])
