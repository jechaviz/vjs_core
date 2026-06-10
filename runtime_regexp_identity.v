module veloscript_core

import strings

fn regexp_annex_b_identity_escapes(pattern string, flags string) string {
	if flags.contains('u') || flags.contains('v') {
		return pattern
	}
	name_indices := regexp_named_group_index_map(pattern)
	capture_count := regexp_capture_group_count(pattern)
	mut out := strings.new_builder(pattern.len)
	mut index := 0
	for index < pattern.len {
		ch := pattern[index]
		if ch != `\\` || index + 1 >= pattern.len {
			out.write_u8(ch)
			index++
			continue
		}
		next := pattern[index + 1]
		if next == `k` {
			handled, replacement, next_index := regexp_named_escape_replacement(pattern, index,
				name_indices)
			if handled {
				out.write_string(replacement)
				index = next_index
				continue
			}
		}
		if next == `0` {
			replacement, annex_b_next := regexp_annex_b_decimal_escape_replacement(pattern, index +
				1)
			out.write_string(replacement)
			index = annex_b_next
			continue
		}
		if next >= `1` && next <= `9` {
			value, next_index := regexp_decimal_escape_number(pattern, index + 1)
			if value > capture_count {
				replacement, annex_b_next := regexp_annex_b_decimal_escape_replacement(pattern,

					index + 1)
				out.write_string(replacement)
				index = annex_b_next
				continue
			}
			out.write_string(pattern[index..next_index])
			index = next_index
			continue
		}
		if next == `x` && !regexp_has_hex_escape_digits(pattern, index + 2, 2) {
			out.write_u8(next)
			index += 2
			continue
		}
		if next == `u` && !regexp_has_hex_escape_digits(pattern, index + 2, 4) {
			out.write_u8(next)
			index += 2
			continue
		}
		if regexp_is_annex_b_identity_letter(next) {
			out.write_u8(next)
			index += 2
			continue
		}
		out.write_u8(ch)
		out.write_u8(next)
		index += 2
	}
	return out.str()
}

fn regexp_has_hex_escape_digits(pattern string, start int, count int) bool {
	if start < 0 || start + count > pattern.len {
		return false
	}
	for offset in 0 .. count {
		if !is_hex_escape_digit(pattern[start + offset]) {
			return false
		}
	}
	return true
}

fn regexp_annex_b_decimal_escape_replacement(pattern string, start int) (string, int) {
	first := pattern[start]
	if first == `8` || first == `9` {
		return first.ascii_str(), start + 1
	}
	value, next := regexp_annex_b_octal_escape_value(pattern, start)
	return regexp_byte_pattern_literal(u8(value)), next
}

fn regexp_annex_b_octal_escape_value(pattern string, start int) (int, int) {
	mut value := int(pattern[start] - `0`)
	mut index := start + 1
	mut limit := if pattern[start] >= `0` && pattern[start] <= `3` { 3 } else { 2 }
	mut count := 1
	for index < pattern.len && count < limit && pattern[index] >= `0` && pattern[index] <= `7` {
		value = value * 8 + int(pattern[index] - `0`)
		index++
		count++
	}
	return value, index
}

fn regexp_byte_pattern_literal(value u8) string {
	if value >= 0x80 {
		return utf32_to_str(u32(value))
	}
	return [value].bytestr()
}

fn regexp_decimal_escape_number(pattern string, start int) (int, int) {
	mut value := 0
	mut index := start
	mut count := 0
	for index < pattern.len && count < 3 && pattern[index] >= `0` && pattern[index] <= `9` {
		value = value * 10 + int(pattern[index] - `0`)
		index++
		count++
	}
	return value, index
}

fn regexp_named_escape_replacement(pattern string, index int, name_indices map[string]int) (bool, string, int) {
	if index + 2 >= pattern.len || pattern[index + 2] != `<` {
		return true, 'k', index + 2
	}
	mut end := index + 3
	for end < pattern.len && pattern[end] != `>` {
		end++
	}
	if end >= pattern.len {
		return true, 'k', index + 2
	}
	name := pattern[index + 3..end]
	group_index := name_indices[name] or { return true, 'k', index + 2 }
	return true, '\\${group_index}', end + 1
}

fn regexp_is_annex_b_identity_letter(ch u8) bool {
	return ((ch >= `A` && ch <= `Z`) || (ch >= `a` && ch <= `z`))
		&& ch !in [`B`, `D`, `P`, `S`, `W`, `b`, `c`, `d`, `f`, `n`, `p`, `r`, `s`, `t`, `u`, `v`, `w`, `x`]
}

fn regexp_named_group_index_map(pattern string) map[string]int {
	mut names := map[string]int{}
	mut group_index := 0
	mut escaped := false
	mut in_class := false
	mut index := 0
	for index < pattern.len {
		ch := pattern[index]
		if escaped {
			escaped = false
			index++
			continue
		}
		if ch == `\\` {
			escaped = true
			index++
			continue
		}
		if ch == `[` {
			in_class = true
			index++
			continue
		}
		if ch == `]` {
			in_class = false
			index++
			continue
		}
		if !in_class && ch == `(` && regexp_is_capturing_group(pattern, index) {
			group_index++
			if regexp_named_group_starts(pattern, index, false) {
				name_end := regexp_named_group_body_start(pattern, index) - 1
				names[pattern[index + 3..name_end]] = group_index
			}
		}
		index++
	}
	return names
}
