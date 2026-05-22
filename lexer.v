module veloscript_core

pub fn lex(source string) ![]Token {
	mut out := []Token{}
	mut i := 0
	for i < source.len {
		ch := source[i]
		if ch <= ` ` {
			i++
			continue
		}
		if ch == `/` && i + 1 < source.len && source[i + 1] == `/` {
			i += 2
			for i < source.len && source[i] != `\n` {
				i++
			}
			continue
		}
		if ch == `/` && i + 1 < source.len && source[i + 1] == `*` {
			i += 2
			for i + 1 < source.len && !(source[i] == `*` && source[i + 1] == `/`) {
				i++
			}
			if i + 1 >= source.len {
				return error('unterminated comment at ${i}')
			}
			i += 2
			continue
		}
		if ch == `/` && can_start_regexp(out) {
			pattern, flags, next := read_regexp_literal(source, i)!
			out << token(.regexp, encode_regexp_literal(pattern, flags), i)
			i = next
			continue
		}
		if is_name_start(ch) {
			start := i
			i++
			for i < source.len && is_name_part(source[i]) {
				i++
			}
			out << token(.name, source[start..i], start)
			continue
		}
		if ch >= `0` && ch <= `9` {
			start := i
			if ch == `0` && i + 1 < source.len && is_numeric_prefix(source[i + 1]) {
				i = read_prefixed_number(source, i)!
				out << token(.number, source[start..i], start)
				continue
			}
			i = read_decimal_digits(source, i)!
			if i < source.len && source[i] == `n` {
				i = read_bigint_suffix(source, i)!
				out << token(.number, source[start..i], start)
				continue
			}
			if i < source.len && source[i] == `.` {
				i++
				i = read_decimal_digits(source, i)!
			}
			if i < source.len && (source[i] == `e` || source[i] == `E`) {
				i = read_exponent_part(source, i)!
			}
			if i < source.len && is_name_part(source[i]) {
				if source[i] == `n` {
					return error('invalid BigInt literal at ${i}')
				}
				return error('invalid numeric literal at ${i}')
			}
			out << token(.number, source[start..i], start)
			continue
		}
		if i + 2 < source.len && source[i..i + 3] == '===' {
			out << token(.strict_eq, '===', i)
			i += 3
			continue
		}
		if i + 2 < source.len && source[i..i + 3] == '!==' {
			out << token(.strict_neq, '!==', i)
			i += 3
			continue
		}
		if i + 2 < source.len && source[i..i + 3] == '...' {
			out << token(.ellipsis, '...', i)
			i += 3
			continue
		}
		if i + 3 < source.len && source[i..i + 4] == '>>>=' {
			out << token(.shift_right_unsigned_assign, '>>>=', i)
			i += 4
			continue
		}
		if i + 2 < source.len {
			three := source[i..i + 3]
			match three {
				'&&=' {
					out << token(.and_assign, '&&=', i)
					i += 3
					continue
				}
				'||=' {
					out << token(.or_assign, '||=', i)
					i += 3
					continue
				}
				'??=' {
					out << token(.nullish_assign, '??=', i)
					i += 3
					continue
				}
				'<<=' {
					out << token(.shift_left_assign, '<<=', i)
					i += 3
					continue
				}
				'>>=' {
					out << token(.shift_right_assign, '>>=', i)
					i += 3
					continue
				}
				'>>>' {
					out << token(.shift_right_unsigned, '>>>', i)
					i += 3
					continue
				}
				'**=' {
					out << token(.star_star_assign, '**=', i)
					i += 3
					continue
				}
				else {}
			}
		}
		if i + 1 < source.len {
			two := source[i..i + 2]
			match two {
				'=>' {
					out << token(.arrow, '=>', i)
					i += 2
					continue
				}
				'==' {
					out << token(.eq, '==', i)
					i += 2
					continue
				}
				'!=' {
					out << token(.neq, '!=', i)
					i += 2
					continue
				}
				'<=' {
					out << token(.lte, '<=', i)
					i += 2
					continue
				}
				'>=' {
					out << token(.gte, '>=', i)
					i += 2
					continue
				}
				'<<' {
					out << token(.shift_left, '<<', i)
					i += 2
					continue
				}
				'>>' {
					out << token(.shift_right, '>>', i)
					i += 2
					continue
				}
				'&&' {
					out << token(.and_and, '&&', i)
					i += 2
					continue
				}
				'||' {
					out << token(.or_or, '||', i)
					i += 2
					continue
				}
				'??' {
					out << token(.question_question, '??', i)
					i += 2
					continue
				}
				'?.' {
					out << token(.question_dot, '?.', i)
					i += 2
					continue
				}
				'++' {
					out << token(.plus_plus, '++', i)
					i += 2
					continue
				}
				'--' {
					out << token(.minus_minus, '--', i)
					i += 2
					continue
				}
				'**' {
					out << token(.star_star, '**', i)
					i += 2
					continue
				}
				'+=' {
					out << token(.plus_assign, '+=', i)
					i += 2
					continue
				}
				'-=' {
					out << token(.minus_assign, '-=', i)
					i += 2
					continue
				}
				'*=' {
					out << token(.star_assign, '*=', i)
					i += 2
					continue
				}
				'/=' {
					out << token(.slash_assign, '/=', i)
					i += 2
					continue
				}
				'&=' {
					out << token(.amp_assign, '&=', i)
					i += 2
					continue
				}
				'|=' {
					out << token(.pipe_assign, '|=', i)
					i += 2
					continue
				}
				'^=' {
					out << token(.caret_assign, '^=', i)
					i += 2
					continue
				}
				else {}
			}
		}
		if ch == `"` || ch == `'` {
			lit, next := read_string(source, i)!
			out << token(.str, lit, i)
			i = next
			continue
		}
		if ch == `\`` {
			lit, next := read_template(source, i)!
			out << token(.template, lit, i)
			i = next
			continue
		}
		match ch {
			`(` { out << token(.lparen, '(', i) }
			`)` { out << token(.rparen, ')', i) }
			`{` { out << token(.lbrace, '{', i) }
			`}` { out << token(.rbrace, '}', i) }
			`[` { out << token(.lbracket, '[', i) }
			`]` { out << token(.rbracket, ']', i) }
			`.` { out << token(.dot, '.', i) }
			`#` { out << token(.hash, '#', i) }
			`,` { out << token(.comma, ',', i) }
			`:` { out << token(.colon, ':', i) }
			`?` { out << token(.question, '?', i) }
			`;` { out << token(.semicolon, ';', i) }
			`=` { out << token(.assign, '=', i) }
			`!` { out << token(.bang, '!', i) }
			`+` { out << token(.plus, '+', i) }
			`-` { out << token(.minus, '-', i) }
			`*` { out << token(.star, '*', i) }
			`/` { out << token(.slash, '/', i) }
			`%` { out << token(.percent, '%', i) }
			`&` { out << token(.amp, '&', i) }
			`|` { out << token(.pipe, '|', i) }
			`^` { out << token(.caret, '^', i) }
			`~` { out << token(.tilde, '~', i) }
			`<` { out << token(.lt, '<', i) }
			`>` { out << token(.gt, '>', i) }
			else { return error('unsupported character `${ch.ascii_str()}` at ${i}') }
		}

		i++
	}
	out << token(.eof, '', source.len)
	return out
}

fn is_numeric_prefix(ch u8) bool {
	return ch in [`b`, `B`, `o`, `O`, `x`, `X`]
}

fn read_prefixed_number(source string, start int) !int {
	prefix := source[start + 1]
	radix := match prefix {
		`b`, `B` { 2 }
		`o`, `O` { 8 }
		`x`, `X` { 16 }
		else { 10 }
	}

	digits_start := start + 2
	i := read_radix_digits(source, digits_start, radix)!
	if i == digits_start {
		return error('invalid numeric literal at ${digits_start}')
	}
	if i < source.len && source[i] == `n` {
		return read_bigint_suffix(source, i)
	}
	if i < source.len && (source[i] == `_` || is_name_part(source[i])
		|| (source[i] >= `0` && source[i] <= `9`)) {
		return error('invalid numeric literal at ${i}')
	}
	return i
}

fn read_radix_digits(source string, start int, radix int) !int {
	mut i := start
	mut previous_separator := false
	for i < source.len {
		ch := source[i]
		if radix_digit_value(ch) >= 0 && radix_digit_value(ch) < radix {
			previous_separator = false
			i++
			continue
		}
		if ch == `_` {
			if i == start || previous_separator || i + 1 >= source.len
				|| radix_digit_value(source[i + 1]) < 0 || radix_digit_value(source[i + 1]) >= radix {
				return error('invalid numeric separator at ${i}')
			}
			previous_separator = true
			i++
			continue
		}
		break
	}
	if previous_separator {
		return error('invalid numeric separator at ${i - 1}')
	}
	return i
}

fn read_bigint_suffix(source string, start int) !int {
	next := start + 1
	if next < source.len
		&& (is_name_part(source[next]) || (source[next] >= `0` && source[next] <= `9`)) {
		return error('invalid BigInt literal at ${next}')
	}
	return next
}

fn radix_digit_value(ch u8) int {
	if ch >= `0` && ch <= `9` {
		return int(ch - `0`)
	}
	if ch >= `a` && ch <= `f` {
		return int(ch - `a`) + 10
	}
	if ch >= `A` && ch <= `F` {
		return int(ch - `A`) + 10
	}
	return -1
}

fn read_decimal_digits(source string, start int) !int {
	mut i := start
	mut previous_separator := false
	for i < source.len {
		ch := source[i]
		if ch >= `0` && ch <= `9` {
			previous_separator = false
			i++
			continue
		}
		if ch == `_` {
			if i == start || previous_separator || i + 1 >= source.len || source[i + 1] < `0`
				|| source[i + 1] > `9` {
				return error('invalid numeric separator at ${i}')
			}
			previous_separator = true
			i++
			continue
		}
		break
	}
	if previous_separator {
		return error('invalid numeric separator at ${i - 1}')
	}
	return i
}

fn read_exponent_part(source string, start int) !int {
	mut i := start + 1
	if i < source.len && (source[i] == `+` || source[i] == `-`) {
		i++
	}
	digits_start := i
	i = read_decimal_digits(source, i)!
	if i == digits_start {
		return error('invalid numeric exponent at ${digits_start}')
	}
	return i
}

fn read_string(source string, start int) !(string, int) {
	quote := source[start]
	mut i := start + 1
	mut bytes := []u8{}
	for i < source.len {
		ch := source[i]
		if ch == quote {
			return bytes.bytestr(), i + 1
		}
		if ch == `\\` && i + 1 < source.len {
			i++
			escaped := source[i]
			if escaped == `x` {
				code, next := read_hex2_escape(source, i + 1)!
				bytes << string_from_utf16_units([f64(code)]).bytes()
				i = next
				continue
			}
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
	return error('unterminated string at ${start}')
}

fn read_unicode_escape(source string, start int) !(string, int) {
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

fn read_template(source string, start int) !(string, int) {
	mut i := start + 1
	mut bytes := []u8{}
	for i < source.len {
		ch := source[i]
		if ch == `\`` {
			return bytes.bytestr(), i + 1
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
