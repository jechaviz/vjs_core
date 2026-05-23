module veloscript_core

fn read_template(source string, start int) !(string, int) {
	mut i := start + 1
	mut bytes := []u8{}
	for i < source.len {
		ch := source[i]
		if ch == `\`` {
			return bytes.bytestr(), i + 1
		}
		if ch == `$` && i + 1 < source.len && source[i + 1] == `{` {
			raw, next := read_template_expression_raw(source, i)!
			bytes << raw.bytes()
			i = next
			continue
		}
		if ch == `\\` && i + 1 < source.len {
			i++
			escaped := source[i]
			if escaped == `u` {
				text, next := read_unicode_escape(source, i)!
				bytes << text.bytes()
				i = next
				continue
			}
			bytes << match escaped {
				`n` { `\n` }
				`t` { `\t` }
				`r` { `\r` }
				else { escaped }
			}

			i++
			continue
		}
		bytes << ch
		i++
	}
	return error('unterminated template at ${start}')
}

fn read_template_expression_raw(source string, start int) !(string, int) {
	mut i := start
	mut depth := 0
	mut bytes := []u8{}
	for i < source.len {
		ch := source[i]
		bytes << ch
		if ch == `\\` && i + 1 < source.len {
			i++
			bytes << source[i]
			i++
			continue
		}
		if ch == `'` || ch == `"` {
			i = copy_quoted_template_expression(source, i + 1, ch, mut bytes)!
			continue
		}
		if ch == `/` && template_slash_starts_regexp(bytes) {
			i = copy_regexp_template_expression(source, i + 1, mut bytes)!
			continue
		}
		if ch == `{` {
			depth++
		} else if ch == `}` {
			depth--
			if depth == 0 {
				return bytes.bytestr(), i + 1
			}
		}
		i++
	}
	return error('unterminated template expression at ${start}')
}

fn copy_quoted_template_expression(source string, start int, quote u8, mut bytes []u8) !int {
	mut i := start
	for i < source.len {
		ch := source[i]
		bytes << ch
		if ch == `\\` && i + 1 < source.len {
			i++
			bytes << source[i]
			i++
			continue
		}
		if ch == quote {
			return i + 1
		}
		i++
	}
	return error('unterminated string in template expression at ${start}')
}

fn template_slash_starts_regexp(bytes []u8) bool {
	if bytes.len <= 1 {
		return true
	}
	mut index := bytes.len - 2
	for index >= 0 && bytes[index] <= ` ` {
		if index == 0 {
			return true
		}
		index--
	}
	return bytes[index] in [`(`, `{`, `[`, `,`, `:`, `?`, `=`, `!`, `&`, `|`, `;`]
}

fn copy_regexp_template_expression(source string, start int, mut bytes []u8) !int {
	mut i := start
	mut in_class := false
	for i < source.len {
		ch := source[i]
		bytes << ch
		if ch == `\\` && i + 1 < source.len {
			i++
			bytes << source[i]
			i++
			continue
		}
		if ch == `[` {
			in_class = true
		} else if ch == `]` {
			in_class = false
		} else if ch == `/` && !in_class {
			i++
			for i < source.len && is_name_part(source[i]) {
				bytes << source[i]
				i++
			}
			return i
		}
		i++
	}
	return error('unterminated regexp in template expression at ${start}')
}

fn read_regexp_literal(source string, start int) !(string, string, int) {
	mut i := start + 1
	mut bytes := []u8{}
	mut in_class := false
	for i < source.len {
		ch := source[i]
		if ch == `\n` || ch == `\r` {
			return error('unterminated regexp literal at ${start}')
		}
		if ch == `\\` && i + 1 < source.len {
			bytes << ch
			i++
			bytes << source[i]
			i++
			continue
		}
		if ch == `[` {
			in_class = true
		} else if ch == `]` {
			in_class = false
		} else if ch == `/` && !in_class {
			i++
			flag_start := i
			for i < source.len && is_name_part(source[i]) {
				i++
			}
			return bytes.bytestr(), source[flag_start..i], i
		}
		bytes << ch
		i++
	}
	return error('unterminated regexp literal at ${start}')
}

fn can_start_regexp(tokens []Token) bool {
	if tokens.len == 0 {
		return true
	}
	previous := tokens[tokens.len - 1]
	if previous.kind == .name {
		return previous.lit in ['return', 'throw', 'case', 'delete', 'typeof', 'void', 'in',
			'instanceof', 'else', 'do', 'yield', 'await']
	}
	return previous.kind in [.lparen, .lbrace, .lbracket, .comma, .colon, .question, .semicolon,
		.assign, .plus_assign, .minus_assign, .star_assign, .star_star_assign, .slash_assign,
		.and_assign, .or_assign, .nullish_assign, .amp_assign, .pipe_assign, .caret_assign,
		.shift_left_assign, .shift_right_assign, .shift_right_unsigned_assign, .bang, .plus, .minus,
		.star, .star_star, .slash, .percent, .amp, .pipe, .caret, .tilde, .shift_left, .shift_right,
		.shift_right_unsigned, .lt, .lte, .gte, .gt, .eq, .strict_eq, .neq, .strict_neq, .and_and,
		.or_or, .arrow, .question_question]
}

fn is_name_start(ch u8) bool {
	return (ch >= `a` && ch <= `z`) || (ch >= `A` && ch <= `Z`) || ch == `_` || ch == `$`
}

fn is_name_part(ch u8) bool {
	return is_name_start(ch) || (ch >= `0` && ch <= `9`)
}
