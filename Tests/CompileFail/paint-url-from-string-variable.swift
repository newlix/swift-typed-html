// error: Paint.url takes an ID, not a String: pass along the ID the value was made as, or write .url("\(text)") for a String known to be one token
import TypedHTML

func icon(gradient: String) -> SVG { SVG(height: .em(1), fill: .url(gradient)) }
