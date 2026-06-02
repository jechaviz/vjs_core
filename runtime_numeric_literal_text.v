module veloscript_core

fn numeric_literal_without_separators(text string) string {
	return numeric_literal_without_separators_until(text, text.len)
}

fn numeric_literal_without_separators_until(text string, end int) string {
	limit := numeric_literal_text_limit(text, end)
	mut first_separator := -1
	for index in 0 .. limit {
		if text[index] == `_` {
			first_separator = index
			break
		}
	}
	if first_separator < 0 {
		if limit == text.len {
			return text
		}
		return text[..limit]
	}
	mut bytes := []u8{cap: limit - 1}
	for index in 0 .. limit {
		ch := text[index]
		if ch != `_` {
			bytes << ch
		}
	}
	return bytes.bytestr()
}

fn numeric_literal_text_limit(text string, end int) int {
	if end < 0 {
		return 0
	}
	if end > text.len {
		return text.len
	}
	return end
}
