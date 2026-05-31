module veloscript_core

fn temporal_utc_offset_string_valid(text string) bool {
	if text.len < 5 || (text[0] != `+` && text[0] != `-`) {
		return false
	}
	body := text[1..]
	if body.len < 4 {
		return false
	}
	if !temporal_two_digit_range(body, 0, 23) {
		return false
	}
	if body.len > 2 && body[2] == `:` {
		return temporal_utc_offset_colon_body_valid(body)
	}
	return temporal_utc_offset_compact_body_valid(body)
}

fn temporal_utc_offset_colon_body_valid(body string) bool {
	if body.len < 5 || body[2] != `:` || !temporal_two_digit_range(body, 3, 59) {
		return false
	}
	if body.len == 5 {
		return true
	}
	if body.len < 8 || body[5] != `:` || !temporal_two_digit_range(body, 6, 59) {
		return false
	}
	if body.len == 8 {
		return true
	}
	return temporal_fractional_suffix_valid(body, 8)
}

fn temporal_utc_offset_compact_body_valid(body string) bool {
	if body.len < 4 || !temporal_two_digit_range(body, 2, 59) {
		return false
	}
	if body.len == 4 {
		return true
	}
	if body.len < 6 || !temporal_two_digit_range(body, 4, 59) {
		return false
	}
	if body.len == 6 {
		return true
	}
	return temporal_fractional_suffix_valid(body, 6)
}

fn temporal_fractional_suffix_valid(text string, dot_index int) bool {
	if text.len <= dot_index + 1 || text[dot_index] != `.` || text.len > dot_index + 10 {
		return false
	}
	for index in dot_index + 1 .. text.len {
		if !is_digit_byte(text[index]) {
			return false
		}
	}
	return true
}

fn temporal_two_digit_range(text string, start int, max int) bool {
	if start + 2 > text.len || !is_digit_byte(text[start]) || !is_digit_byte(text[start + 1]) {
		return false
	}
	value := (int(text[start]) - int(`0`)) * 10 + int(text[start + 1]) - int(`0`)
	return value <= max
}
