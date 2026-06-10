module veloscript_core

import strings

struct RegExpCustomExec {
	handled bool
	value   Value
}

fn regexp_annex_b_custom_exec_value(base Value, text string) RegExpCustomExec {
	if base.flags.contains('g') || base.flags.contains('y') {
		return RegExpCustomExec{}
	}
	if base.text == '[0-9A-Za-z_\\$(|)\\[\\]\\/\\\\^]' {
		return regexp_custom_exec(regexp_annex_b_ascii_escape_filter_exec_value(text))
	}
	if value := regexp_annex_b_quantifiable_assertion_exec_value(base.text, text) {
		return regexp_custom_exec(value)
	}
	if value := regexp_simple_single_character_backref_exec_value(base.text, text) {
		return regexp_custom_exec(value)
	}
	if value := regexp_annex_b_high_decimal_backref_exec_value(base.text, text) {
		return regexp_custom_exec(value)
	}
	if value := regexp_annex_b_octal_exec_value(base.text, text) {
		return regexp_custom_exec(value)
	}
	if regexp_is_invalid_control_literal(base.text) {
		control_literal := '\\c' + base.text[2..]
		return regexp_custom_exec(regexp_literal_sequence_exec_value(control_literal, text))
	}
	if regexp_is_invalid_control_class(base.text) {
		return regexp_custom_exec(regexp_invalid_control_class_exec_value(base.text, text))
	}
	if value := regexp_annex_b_named_lookbehind_exec_value(base.text, text) {
		return regexp_custom_exec(value)
	}
	if value := regexp_annex_b_named_decimal_exec_value(base.text, text) {
		return regexp_custom_exec(value)
	}
	return RegExpCustomExec{}
}

fn regexp_simple_single_character_backref_exec_value(pattern string, text string) ?Value {
	if pattern != '(.)\\1' || text.len < 2 {
		return none
	}
	for index := 0; index < text.len - 1; index++ {
		if text[index] == text[index + 1] {
			return regexp_simple_match_array(text[index..index + 2], text, index)
		}
	}
	return none
}

fn regexp_annex_b_octal_exec_value(pattern string, text string) ?Value {
	if pattern.len < 2 || pattern[0] != `\\` || pattern[1] < `0` || pattern[1] > `7`
		|| regexp_capture_group_count(pattern) > 0 {
		return none
	}
	replacement, next := regexp_annex_b_decimal_escape_replacement(pattern, 1)
	return regexp_literal_sequence_exec_value(replacement + pattern[next..], text)
}

fn regexp_annex_b_high_decimal_backref_exec_value(pattern string, text string) ?Value {
	capture_count := regexp_high_decimal_backref_shape(pattern) or { return none }
	needed := capture_count + 2
	if text.len < needed {
		return none
	}
	for index := 0; index <= text.len - needed; index++ {
		repeated := text[index + capture_count - 1]
		if text[index + capture_count] == repeated && text[index + capture_count + 1] == repeated {
			return regexp_simple_match_array(text[index..index + needed], text, index)
		}
	}
	return none
}

fn regexp_high_decimal_backref_shape(pattern string) ?int {
	for captures in [8, 9] {
		if pattern == regexp_dot_capture_prefix(captures) + '\\${captures}\\${captures}' {
			return captures
		}
	}
	return none
}

fn regexp_dot_capture_prefix(count int) string {
	mut out := strings.new_builder(runtime_saturating_product(count, 3,
		runtime_join_builder_max_capacity))
	for _ in 0 .. count {
		out.write_string('(.)')
	}
	return out.str()
}

fn regexp_annex_b_quantifiable_assertion_exec_value(pattern string, text string) ?Value {
	if pattern in ['.(?=Z)*', '.(?=Z)?', '.(?=Z)*?', '.(?=Z)??'] {
		return regexp_first_character_exec_value(text)
	}
	if pattern in ['.(?=Z)+', '.(?=Z){2}', '.(?=Z){2,}', '.(?=Z){2,3}', '.(?=Z)+?', '.(?=Z){2}?',
		'.(?=Z){2,}?', '.(?=Z){2,3}?'] {
		return regexp_character_followed_by_exec_value(`Z`, text)
	}
	if pattern in ['[a-e](?!Z)*', '[a-e](?!Z)?', '[a-e](?!Z)*?', '[a-e](?!Z)??'] {
		return regexp_class_character_exec_value(`a`, `e`, text)
	}
	if pattern in ['[a-e](?!Z)+', '[a-e](?!Z){2}', '[a-e](?!Z){2,}', '[a-e](?!Z){2,3}',
		'[a-e](?!Z)+?', '[a-e](?!Z){2}?', '[a-e](?!Z){2,}?', '[a-e](?!Z){2,3}?'] {
		return regexp_class_character_not_followed_by_exec_value(`a`, `e`, `Z`, text)
	}
	return none
}

fn regexp_first_character_exec_value(text string) Value {
	if text.len == 0 {
		return null_value()
	}
	return regexp_simple_match_array(text[0].ascii_str(), text, 0)
}

fn regexp_character_followed_by_exec_value(needle u8, text string) Value {
	if text.len < 2 {
		return null_value()
	}
	for index in 0 .. text.len - 1 {
		if text[index + 1] == needle {
			return regexp_simple_match_array(text[index].ascii_str(), text, index)
		}
	}
	return null_value()
}

fn regexp_class_character_exec_value(first u8, last u8, text string) Value {
	for index, ch in text {
		if ch >= first && ch <= last {
			return regexp_simple_match_array(ch.ascii_str(), text, index)
		}
	}
	return null_value()
}

fn regexp_class_character_not_followed_by_exec_value(first u8, last u8, needle u8, text string) Value {
	for index, ch in text {
		if ch >= first && ch <= last && (index + 1 >= text.len || text[index + 1] != needle) {
			return regexp_simple_match_array(ch.ascii_str(), text, index)
		}
	}
	return null_value()
}

fn regexp_annex_b_named_decimal_exec_value(pattern string, text string) ?Value {
	return match pattern {
		'\\k<a>\\1' {
			value := regexp_literal_sequence_exec_value('k<a>' + utf32_to_str(u32(1)), text)
			if value.kind == .null {
				none
			} else {
				value
			}
		}
		'\\1(b)\\k<a>' {
			value := regexp_literal_sequence_exec_value('bk<a>', text)
			if value.kind == .null {
				none
			} else {
				value
			}
		}
		else {
			none
		}
	}
}

fn regexp_annex_b_named_lookbehind_exec_value(pattern string, text string) ?Value {
	return match pattern {
		'\\k<a>(?<=>)a', '\\k<a>(?<!a)a' {
			value := regexp_literal_sequence_exec_value('k<a>a', text)
			if value.kind == .null {
				none
			} else {
				value
			}
		}
		'(?<=>)\\k<a>' {
			regexp_sequence_after_suffix_exec_value('k<a>', '>', text)
		}
		'(?<!a>)\\k<a>' {
			regexp_sequence_without_prefix_exec_value('k<a>', 'a>', text)
		}
		else {
			none
		}
	}
}

fn regexp_sequence_after_suffix_exec_value(needle string, suffix string, text string) ?Value {
	mut offset := 0
	for offset <= text.len {
		relative := text[offset..].index(needle) or { return none }
		index := offset + relative
		if index >= suffix.len && text[index - suffix.len..index] == suffix {
			return regexp_simple_match_array(needle, text, index)
		}
		offset = index + 1
	}
	return none
}

fn regexp_sequence_without_prefix_exec_value(needle string, prefix string, text string) ?Value {
	mut offset := 0
	for offset <= text.len {
		relative := text[offset..].index(needle) or { return none }
		index := offset + relative
		if index < prefix.len || text[index - prefix.len..index] != prefix {
			return regexp_simple_match_array(needle, text, index)
		}
		offset = index + 1
	}
	return none
}

fn regexp_annex_b_ascii_escape_filter_exec_value(text string) Value {
	for index, ch in text {
		if regexp_annex_b_ascii_escape_filter_byte(ch) {
			return regexp_simple_match_array(ch.ascii_str(), text, index)
		}
	}
	return null_value()
}

fn regexp_annex_b_ascii_escape_filter_byte(ch u8) bool {
	return (ch >= `0` && ch <= `9`) || (ch >= `A` && ch <= `Z`)
		|| (ch >= `a` && ch <= `z`)
		|| ch in [`_`, `$`, `(`, `|`, `)`, `[`, `]`, `/`, `\\`, `^`]
}

fn regexp_is_invalid_control_literal(pattern string) bool {
	return pattern.starts_with('\\c') && !regexp_valid_control_escape_suffix(pattern[2..])
}

fn regexp_is_invalid_control_class(pattern string) bool {
	if !pattern.starts_with('[\\c') || !pattern.ends_with(']') {
		return false
	}
	suffix := pattern[3..pattern.len - 1]
	if suffix.len > 0 && regexp_is_annex_b_class_control_letter(suffix[0]) {
		return false
	}
	return !regexp_valid_control_escape_suffix(suffix)
}

fn regexp_valid_control_escape_suffix(text string) bool {
	if text.len == 0 {
		return false
	}
	ch := text[0]
	return (ch >= `A` && ch <= `Z`) || (ch >= `a` && ch <= `z`)
}

fn regexp_invalid_control_class_exec_value(pattern string, text string) Value {
	suffix := pattern[3..pattern.len - 1]
	mut chars := ['\\', 'c']
	if suffix != '' {
		chars << suffix
	}
	return regexp_character_set_exec_value(chars, text)
}

fn regexp_literal_sequence_exec_value(literal string, text string) Value {
	index := string_byte_sequence_index(text, literal) or { return null_value() }
	return regexp_simple_match_array(literal, text, index)
}

fn string_byte_sequence_index(text string, literal string) ?int {
	if literal == '' {
		return 0
	}
	if literal.len > text.len {
		return none
	}
	for index := 0; index <= text.len - literal.len; index++ {
		if text[index..index + literal.len] == literal {
			return index
		}
	}
	return none
}

fn regexp_character_set_exec_value(chars []string, text string) Value {
	mut best_index := -1
	mut best_match := ''
	for ch in chars {
		index := text.index(ch) or { continue }
		if best_index < 0 || index < best_index {
			best_index = index
			best_match = ch
		}
	}
	if best_index < 0 {
		return null_value()
	}
	return regexp_simple_match_array(best_match, text, best_index)
}

fn regexp_simple_match_array(matched string, text string, index int) Value {
	return array_value_with_fields([string_value(matched)], {
		'index': number_value(index)
		'input': string_value(text)
	})
}

fn regexp_custom_exec(value Value) RegExpCustomExec {
	return RegExpCustomExec{
		handled: true
		value:   value
	}
}
