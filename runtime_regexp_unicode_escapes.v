module veloscript_core

import strings

fn regexp_pcre_unicode_escapes(pattern string) string {
	mut out := strings.new_builder(pattern.len)
	mut index := 0
	for index < pattern.len {
		if pattern[index] == `\\` && index + 1 < pattern.len {
			next := pattern[index + 1]
			if next == `u` {
				handled, replacement, next_index := regexp_pcre_unicode_escape(pattern, index)
				if handled {
					out.write_string(replacement)
					index = next_index
					continue
				}
			}
			if next == `x` {
				handled, replacement, next_index := regexp_pcre_hex_escape(pattern, index)
				if handled {
					out.write_string(replacement)
					index = next_index
					continue
				}
			}
		}
		out.write_u8(pattern[index])
		index++
	}
	return out.str()
}

fn regexp_pcre_unicode_escape(pattern string, index int) (bool, string, int) {
	if index + 2 < pattern.len && pattern[index + 2] == `{` {
		code, next := regexp_unicode_braced_code(pattern, index + 3) or { return false, '', index }
		if !regexp_code_point_is_supported_escape(code) {
			return false, '', index
		}
		return true, regexp_pcre_literal_escape(regexp_pcre_escape_code_point(code)), next
	}
	code, next := read_hex4_escape(pattern, index + 2) or { return false, '', index }
	if !regexp_code_point_is_supported_escape(code) {
		return false, '', index
	}
	return true, regexp_pcre_literal_escape(regexp_pcre_escape_code_point(code)), next
}

fn regexp_pcre_hex_escape(pattern string, index int) (bool, string, int) {
	code, next := read_hex2_escape(pattern, index + 2) or { return false, '', index }
	return true, regexp_pcre_literal_escape(code), next
}

fn regexp_unicode_braced_code(pattern string, start int) ?(int, int) {
	mut code := 0
	mut index := start
	for index < pattern.len && pattern[index] != `}` {
		ch := pattern[index]
		if !is_hex_escape_digit(ch) {
			return none
		}
		code = code * 16 + hex_escape_digit_value(ch)
		if code > 0x10ffff {
			return none
		}
		index++
	}
	if index == start || index >= pattern.len || pattern[index] != `}` {
		return none
	}
	return code, index + 1
}

fn regexp_code_point_is_supported_escape(code int) bool {
	return code >= 0 && code <= 0x10ffff
}

fn regexp_pcre_escape_code_point(code int) int {
	if code >= 0xd800 && code <= 0xdfff {
		return 0xe000 + (code - 0xd800)
	}
	return code
}

fn regexp_pcre_literal_escape(code int) string {
	if regexp_ascii_regex_syntax(code) {
		return '\\' + utf32_to_str(u32(code))
	}
	return utf32_to_str(u32(code))
}

fn regexp_ascii_regex_syntax(code int) bool {
	return code in [`^`, `$`, `\\`, `.`, `*`, `+`, `?`, `(`, `)`, `[`, `]`, `{`, `}`, `|`, `-`]
}
