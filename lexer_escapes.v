module veloscript_core

fn read_unicode_escape(source string, start int) !(string, int) {
	if start + 1 < source.len && source[start + 1] == `{` {
		return read_unicode_code_point_escape(source, start + 2)
	}
	code, next_value := read_hex4_escape(source, start + 1)!
	mut next := next_value
	if is_high_surrogate(code) && next + 6 <= source.len && source[next] == `\\`
		&& source[next + 1] == `u` {
		low, low_next := read_hex4_escape(source, next + 2) or {
			return utf32_to_str(u32(code)), next
		}
		if is_low_surrogate(low) {
			next = low_next
			return utf32_to_str(u32(((code - 0xd800) * 0x400) + (low - 0xdc00) + 0x10000)), next
		}
	}
	return utf32_to_str(u32(code)), next
}

fn read_unicode_code_point_escape(source string, start int) !(string, int) {
	mut code := 0
	mut index := start
	for index < source.len && source[index] != `}` {
		ch := source[index]
		if !is_hex_escape_digit(ch) {
			return error('invalid unicode escape at ${index}')
		}
		code = code * 16 + hex_escape_digit_value(ch)
		if code > 0x10ffff {
			return error('invalid unicode escape at ${index}')
		}
		index++
	}
	if index == start || index >= source.len || source[index] != `}` {
		return error('invalid unicode escape at ${start}')
	}
	return utf32_to_str(u32(code)), index + 1
}

fn read_hex2_escape(source string, start int) !(int, int) {
	if start + 2 > source.len {
		return error('short hex escape at ${start}')
	}
	mut code := 0
	for offset in 0 .. 2 {
		ch := source[start + offset]
		if !is_hex_escape_digit(ch) {
			return error('invalid hex escape at ${start + offset}')
		}
		code = code * 16 + hex_escape_digit_value(ch)
	}
	return code, start + 2
}

fn read_hex4_escape(source string, start int) !(int, int) {
	if start + 4 > source.len {
		return error('short unicode escape at ${start}')
	}
	mut code := 0
	for offset in 0 .. 4 {
		ch := source[start + offset]
		if !is_hex_escape_digit(ch) {
			return error('invalid unicode escape at ${start + offset}')
		}
		code = code * 16 + hex_escape_digit_value(ch)
	}
	return code, start + 4
}

fn read_annex_b_octal_escape(source string, start int) (int, int) {
	mut code := int(source[start] - `0`)
	mut next := start + 1
	limit := if source[start] <= `3` { 3 } else { 2 }
	for next < source.len && next - start < limit && is_octal_escape_digit(source[next]) {
		code = code * 8 + int(source[next] - `0`)
		next++
	}
	return code, next
}

fn is_octal_escape_digit(ch u8) bool {
	return ch >= `0` && ch <= `7`
}

fn is_hex_escape_digit(ch u8) bool {
	return (ch >= `0` && ch <= `9`) || (ch >= `a` && ch <= `f`) || (ch >= `A` && ch <= `F`)
}

fn hex_escape_digit_value(ch u8) int {
	if ch >= `0` && ch <= `9` {
		return int(ch - `0`)
	}
	if ch >= `a` && ch <= `f` {
		return int(ch - `a`) + 10
	}
	if ch >= `A` && ch <= `F` {
		return int(ch - `A`) + 10
	}
	return 0
}
