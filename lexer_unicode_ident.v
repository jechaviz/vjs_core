module veloscript_core

import strings

struct NameTokenChunk {
	ok   bool
	lit  string
	next int
}

fn can_start_name_token_at(source string, index int) bool {
	return is_name_start_at(source, index) || is_unicode_identifier_escape_start_at(source, index)
}

fn read_name_token(source string, start int) !(string, int) {
	first := read_name_token_chunk(source, start, true)!
	if !first.ok {
		return error('invalid identifier at ${start}')
	}
	mut out := strings.new_builder(first.lit.len + 8)
	out.write_string(first.lit)
	mut i := first.next
	for i < source.len {
		part := read_name_token_chunk(source, i, false)!
		if !part.ok {
			break
		}
		out.write_string(part.lit)
		i = part.next
	}
	return out.str(), i
}

fn read_name_token_chunk(source string, index int, start bool) !NameTokenChunk {
	if index >= source.len {
		return NameTokenChunk{}
	}
	if is_unicode_identifier_escape_start_at(source, index) {
		lit, next := read_unicode_escape(source, index + 1)!
		valid := if start { is_name_start_at(lit, 0) } else { is_name_part_at(lit, 0) }
		if !valid {
			return error('invalid identifier unicode escape at ${index}')
		}
		return NameTokenChunk{
			ok:   true
			lit:  lit
			next: next
		}
	}
	next := if start {
		read_name_start_end(source, index)
	} else {
		read_name_part_end(source, index)
	}
	if next == index {
		return NameTokenChunk{}
	}
	return NameTokenChunk{
		ok:   true
		lit:  source[index..next]
		next: next
	}
}

fn is_unicode_identifier_escape_start_at(source string, index int) bool {
	return index + 1 < source.len && source[index] == `\\` && source[index + 1] == `u`
}

fn is_name_start_at(source string, index int) bool {
	if index >= source.len {
		return false
	}
	return is_name_start(source[index]) || read_non_ascii_utf8_end(source, index) > index
}

fn is_name_part_at(source string, index int) bool {
	if index >= source.len {
		return false
	}
	return is_name_part(source[index]) || read_non_ascii_utf8_end(source, index) > index
}

fn read_name_token_end(source string, start int) int {
	mut i := read_name_start_end(source, start)
	for i < source.len {
		next := read_name_part_end(source, i)
		if next == i {
			break
		}
		i = next
	}
	return i
}

fn read_name_start_end(source string, index int) int {
	if index >= source.len {
		return index
	}
	if is_name_start(source[index]) {
		return index + 1
	}
	return read_non_ascii_utf8_end(source, index)
}

fn read_name_part_end(source string, index int) int {
	if index >= source.len {
		return index
	}
	if is_name_part(source[index]) {
		return index + 1
	}
	return read_non_ascii_utf8_end(source, index)
}

fn read_non_ascii_utf8_end(source string, index int) int {
	lead := source[index]
	if lead >= 0xc2 && lead <= 0xdf {
		if index + 1 < source.len && is_utf8_continuation(source[index + 1]) {
			return index + 2
		}
		return index
	}
	if lead == 0xe0 {
		if has_utf8_continuations(source, index, 0xa0, 0xbf, 2) {
			return index + 3
		}
		return index
	}
	if lead >= 0xe1 && lead <= 0xec {
		if has_utf8_continuations(source, index, 0x80, 0xbf, 2) {
			return index + 3
		}
		return index
	}
	if lead == 0xed {
		if has_utf8_continuations(source, index, 0x80, 0x9f, 2) {
			return index + 3
		}
		return index
	}
	if lead >= 0xee && lead <= 0xef {
		if has_utf8_continuations(source, index, 0x80, 0xbf, 2) {
			return index + 3
		}
		return index
	}
	if lead == 0xf0 {
		if has_utf8_continuations(source, index, 0x90, 0xbf, 3) {
			return index + 4
		}
		return index
	}
	if lead >= 0xf1 && lead <= 0xf3 {
		if has_utf8_continuations(source, index, 0x80, 0xbf, 3) {
			return index + 4
		}
		return index
	}
	if lead == 0xf4 {
		if has_utf8_continuations(source, index, 0x80, 0x8f, 3) {
			return index + 4
		}
	}
	return index
}

fn has_utf8_continuations(source string, index int, second_min u8, second_max u8, count int) bool {
	if index + count >= source.len {
		return false
	}
	second := source[index + 1]
	if second < second_min || second > second_max {
		return false
	}
	for offset in 2 .. count + 1 {
		if !is_utf8_continuation(source[index + offset]) {
			return false
		}
	}
	return true
}

fn is_utf8_continuation(ch u8) bool {
	return ch >= 0x80 && ch <= 0xbf
}
