module veloscript_core

fn js_trim_whitespace(text string) string {
	mut start := 0
	mut end := text.len
	for start < end {
		width := js_whitespace_width_at(text, start) or { break }
		start += width
	}
	for end > start {
		width := js_whitespace_width_before(text, end) or { break }
		end -= width
	}
	return text[start..end]
}

fn js_whitespace_width_before(text string, end int) ?int {
	for width in [3, 2, 1] {
		start := end - width
		if start >= 0 {
			if matched := js_whitespace_width_at(text, start) {
				if matched == width {
					return width
				}
			}
		}
	}
	return none
}

fn js_whitespace_width_at(text string, index int) ?int {
	ch := text[index]
	if ch == 0x20 || (ch >= 0x09 && ch <= 0x0d) {
		return 1
	}
	if index + 1 < text.len && ch == 0xc2 && text[index + 1] == 0xa0 {
		return 2
	}
	if index + 2 >= text.len {
		return none
	}
	second := text[index + 1]
	third := text[index + 2]
	if ch == 0xe1 && second == 0x9a && third == 0x80 {
		return 3
	}
	if ch == 0xe2 && second == 0x80 && ((third >= 0x80 && third <= 0x8a)
		|| third == 0xa8 || third == 0xa9 || third == 0xaf) {
		return 3
	}
	if ch == 0xe2 && second == 0x81 && third == 0x9f {
		return 3
	}
	if ch == 0xe3 && second == 0x80 && third == 0x80 {
		return 3
	}
	if ch == 0xef && second == 0xbb && third == 0xbf {
		return 3
	}
	return none
}
