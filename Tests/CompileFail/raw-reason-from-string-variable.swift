// error: reason takes Words, not a String: pass along the Words the text was made as, or write "\(text)" for a String known never to be empty
@_spi(Raw) import TypedHTML

let why = "a vendor's widget"
let embed = Raw(reason: why, html: "<x-widget></x-widget>")
