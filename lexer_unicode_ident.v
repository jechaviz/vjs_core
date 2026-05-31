module veloscript_core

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
