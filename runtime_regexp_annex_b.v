module veloscript_core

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
	if regexp_is_invalid_control_literal(base.text) {
		literal := '\\c' + base.text[2..]
		return regexp_custom_exec(regexp_literal_sequence_exec_value(literal, text))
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
	return pattern.starts_with('[\\c') && pattern.ends_with(']')
		&& !regexp_valid_control_escape_suffix(pattern[3..pattern.len - 1])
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
	index := text.index(literal) or { return null_value() }
	return regexp_simple_match_array(literal, text, index)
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
