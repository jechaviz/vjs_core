module veloscript_core

fn test_lexer_reads_dom_script_tokens() {
	tokens := lex('document.title = "Demo";') or { panic(err.msg()) }
	assert tokens[0].lit == 'document'
	assert tokens[1].kind == .dot
	assert tokens[2].lit == 'title'
	assert tokens[4].lit == 'Demo'
	assert tokens.last().kind == .eof
}

fn test_lexer_reads_optional_chaining_tokens() {
	tokens := lex('obj?.prop ?? fn?.()') or { panic(err.msg()) }
	assert tokens[1].kind == .question_dot
	assert tokens[3].kind == .question_question
	assert tokens[5].kind == .question_dot
	assert tokens[6].kind == .lparen
}

fn test_lexer_reads_logical_assignment_tokens() {
	tokens := lex('a &&= b; c ||= d; e ??= f') or { panic(err.msg()) }
	assert tokens[1].kind == .and_assign
	assert tokens[5].kind == .or_assign
	assert tokens[9].kind == .nullish_assign
}

fn test_lexer_reads_bitwise_tokens() {
	tokens := lex('a & b | c ^ ~d; x <<= 1; y >>= 2; z >>>= 3; q >>> 1; r << 2; s >> 3') or {
		panic(err.msg())
	}
	assert tokens[1].kind == .amp
	assert tokens[3].kind == .pipe
	assert tokens[5].kind == .caret
	assert tokens[6].kind == .tilde
	assert tokens[10].kind == .shift_left_assign
	assert tokens[14].kind == .shift_right_assign
	assert tokens[18].kind == .shift_right_unsigned_assign
	assert tokens[22].kind == .shift_right_unsigned
	assert tokens[26].kind == .shift_left
	assert tokens[30].kind == .shift_right
}

fn test_lexer_reads_exponentiation_tokens() {
	tokens := lex('a ** b; x **= 3') or { panic(err.msg()) }
	assert tokens[1].kind == .star_star
	assert tokens[5].kind == .star_star_assign
}

fn test_lexer_reads_compound_operator_table() {
	source := 'a === b !== c ... d >>>= e &&= f ||= g ??= h <<= i >>= j >>> k **= l => m == n != o <= p >= q << r >> s && t || u ?? v ?.w ++x --y ** z += aa -= bb *= cc /= dd &= ee |= ff ^= gg'
	tokens := lex(source) or { panic(err.msg()) }
	mut kinds := []TokenKind{}
	for item in tokens {
		if item.kind != .name && item.kind != .eof {
			kinds << item.kind
		}
	}
	assert kinds == [.strict_eq, .strict_neq, .ellipsis, .shift_right_unsigned_assign, .and_assign,
		.or_assign, .nullish_assign, .shift_left_assign, .shift_right_assign, .shift_right_unsigned,
		.star_star_assign, .arrow, .eq, .neq, .lte, .gte, .shift_left, .shift_right, .and_and,
		.or_or, .question_question, .question_dot, .plus_plus, .minus_minus, .star_star, .plus_assign,
		.minus_assign, .star_assign, .slash_assign, .amp_assign, .pipe_assign, .caret_assign]
}

fn test_lexer_reads_numeric_separator_tokens() {
	tokens := lex('var n = 1_000.5_25;') or { panic(err.msg()) }
	assert tokens[3].kind == .number
	assert tokens[3].lit == '1_000.5_25'
}

fn test_lexer_reads_prefixed_numeric_literal_tokens() {
	tokens := lex('0b1010_0101 + 0o755 + 0xFF_A0;') or { panic(err.msg()) }
	assert tokens[0].kind == .number
	assert tokens[0].lit == '0b1010_0101'
	assert tokens[2].lit == '0o755'
	assert tokens[4].lit == '0xFF_A0'
}

fn test_lexer_reads_bigint_literal_tokens() {
	tokens := lex('1n + 1_000n + 0x10n;') or { panic(err.msg()) }
	assert tokens[0].kind == .number
	assert tokens[0].lit == '1n'
	assert tokens[2].lit == '1_000n'
	assert tokens[4].lit == '0x10n'
}

fn test_lexer_reads_numeric_exponent_literals() {
	tokens := lex('1e3 + 2.5e+2 + 1e1_0;') or { panic(err.msg()) }
	assert tokens[0].lit == '1e3'
	assert tokens[2].lit == '2.5e+2'
	assert tokens[4].lit == '1e1_0'
}

fn test_lexer_reads_unicode_string_escapes() {
	tokens := lex('"\\u0056\\u0065\\u006c\\u006f"; "\\ud834\\udf06"; "\\u{10401}";') or {
		panic(err.msg())
	}
	assert tokens[0].lit == 'Velo'
	assert tokens[2].lit == utf32_to_str(u32(0x1d306))
	assert tokens[4].lit == utf32_to_str(u32(0x10401))
}

fn test_lexer_reads_utf8_identifier_names() {
	tokens := lex('function f(ms, µs) { return µs + ms; }') or { panic(err.msg()) }
	assert tokens[5].kind == .name
	assert tokens[5].lit == 'µs'
	assert tokens[9].kind == .name
	assert tokens[9].lit == 'µs'
}

fn test_lexer_reads_unicode_escape_identifier_names() {
	tokens := lex('function \\u0061(\\u{62}, \\u0063) { return b + c; }') or { panic(err.msg()) }
	assert tokens[1].lit == 'a'
	assert tokens[3].lit == 'b'
	assert tokens[5].lit == 'c'
}

fn test_lexer_reads_hex_string_escapes_as_code_units() {
	tokens := lex('"\\x41\\xfeZ";') or { panic(err.msg()) }
	assert tokens[0].lit == 'A' + utf32_to_str(u32(0xfe)) + 'Z'
}

fn test_lexer_reads_control_string_escapes() {
	tokens := lex('"\\b\\t\\n\\v\\f\\r";') or { panic(err.msg()) }
	assert tokens[0].lit == [u8(0x08), 0x09, 0x0a, 0x0b, 0x0c, 0x0d].bytestr()
}

fn test_lexer_reads_annex_b_octal_string_escapes() {
	tokens := lex("'\\07';") or { panic(err.msg()) }
	assert tokens[0].lit == string_from_utf16_units([f64(7)])
}

fn test_lexer_preserves_template_expression_escapes() {
	source := '`' + '$' + '{' + "'\\07'" + '}`;'
	tokens := lex(source) or { panic(err.msg()) }
	assert tokens[0].lit == '$' + '{' + "'\\07'" + '}'
}

fn test_lexer_template_expression_allows_regexp_with_quote() {
	source := '`' + '$' + '{propertyKey.replace(/' + "'" + '/g, "\\\\' + "'" + '")}`;'
	tokens := lex(source) or { panic(err.msg()) }
	assert tokens[0].kind == .template
	assert tokens[0].lit == '$' + '{propertyKey.replace(/' + "'" + '/g, "\\\\' + "'" + '")}'
}

fn test_lexer_rejects_invalid_string_hex_escapes() {
	for source in ['"\\x"', '"\\x0"', '"\\x0g"', '"\\u00g1"'] {
		lex(source) or {
			assert err.msg().contains('escape')
			continue
		}
		assert false
	}
}

fn test_lexer_rejects_invalid_numeric_separators() {
	for source in ['1__0', '1_', '1_.2', '1._2', '0b_1', '0x1_'] {
		lex(source) or {
			assert err.msg().contains('invalid numeric separator')
			continue
		}
		assert false
	}
}

fn test_lexer_rejects_invalid_prefixed_numeric_literals() {
	for source in ['0b102', '0o8', '0xg'] {
		lex(source) or {
			assert err.msg().contains('invalid numeric literal')
			continue
		}
		assert false
	}
}

fn test_lexer_rejects_invalid_numeric_exponents() {
	for source in ['1e', '1e+', '1e_1'] {
		lex(source) or {
			assert err.msg().contains('invalid numeric')
			continue
		}
		assert false
	}
}

fn test_lexer_accepts_leading_dot_numeric_literals() {
	tokens := lex('.1 + -.2e3 + obj.x') or { panic(err.msg()) }
	assert tokens[0].kind == .number
	assert tokens[0].lit == '.1'
	assert tokens[3].kind == .number
	assert tokens[3].lit == '.2e3'
	assert tokens[6].kind == .dot
}

fn test_lexer_rejects_invalid_bigint_literals() {
	for source in ['1n2', '1nn', '0x1n2', '1.0n'] {
		lex(source) or {
			assert err.msg().contains('BigInt') || err.msg().contains('unsupported character')
			continue
		}
		assert false
	}
}

fn test_lexer_reads_regexp_literals_without_breaking_division() {
	tokens := lex('var x = 8 / 2; /a\\/b/i.test("a/b");') or { panic(err.msg()) }
	assert tokens[4].kind == .slash
	assert tokens[7].kind == .regexp
	pattern, flags := regexp_literal_parts(tokens[7].lit) or { panic(err.msg()) }
	assert pattern == r'a\/b'
	assert flags == 'i'
}

fn test_lexer_regexp_context_keeps_division_distinct() {
	tokens := lex('return /x/.test(s); a = /y/; a / b;') or { panic(err.msg()) }
	assert tokens[1].kind == .regexp
	assert tokens[10].kind == .regexp
	assert tokens[13].kind == .slash
}

fn test_lexer_blocks_unknown_characters() {
	lex('a @ b') or {
		assert err.msg().contains('unsupported character')
		return
	}
	assert false
}
