module veloscript_core

struct LexerOperator {
	kind  TokenKind
	lit   string
	width int
}

fn lexer_token_capacity(source_len int) int {
	if source_len <= 128 {
		return source_len + 1
	}
	if source_len <= 8192 {
		return source_len / 2 + 16
	}
	return 4096
}

fn lexer_compound_operator(source string, index int) ?LexerOperator {
	remaining := source.len - index
	if remaining >= 4 && source[index] == `>` && source[index + 1] == `>`
		&& source[index + 2] == `>` && source[index + 3] == `=` {
		return lexer_operator(.shift_right_unsigned_assign, '>>>=', 4)
	}
	if remaining >= 3 {
		if op := lexer_three_byte_operator(source[index], source[index + 1], source[index + 2]) {
			return op
		}
	}
	if remaining >= 2 {
		if op := lexer_two_byte_operator(source[index], source[index + 1]) {
			return op
		}
	}
	return none
}

fn lexer_three_byte_operator(first u8, second u8, third u8) ?LexerOperator {
	match first {
		`=` {
			if second == `=` && third == `=` {
				return lexer_operator(.strict_eq, '===', 3)
			}
		}
		`!` {
			if second == `=` && third == `=` {
				return lexer_operator(.strict_neq, '!==', 3)
			}
		}
		`.` {
			if second == `.` && third == `.` {
				return lexer_operator(.ellipsis, '...', 3)
			}
		}
		`&` {
			if second == `&` && third == `=` {
				return lexer_operator(.and_assign, '&&=', 3)
			}
		}
		`|` {
			if second == `|` && third == `=` {
				return lexer_operator(.or_assign, '||=', 3)
			}
		}
		`?` {
			if second == `?` && third == `=` {
				return lexer_operator(.nullish_assign, '??=', 3)
			}
		}
		`<` {
			if second == `<` && third == `=` {
				return lexer_operator(.shift_left_assign, '<<=', 3)
			}
		}
		`>` {
			if second == `>` && third == `=` {
				return lexer_operator(.shift_right_assign, '>>=', 3)
			}
			if second == `>` && third == `>` {
				return lexer_operator(.shift_right_unsigned, '>>>', 3)
			}
		}
		`*` {
			if second == `*` && third == `=` {
				return lexer_operator(.star_star_assign, '**=', 3)
			}
		}
		else {}
	}

	return none
}

fn lexer_two_byte_operator(first u8, second u8) ?LexerOperator {
	match first {
		`=` {
			if second == `>` {
				return lexer_operator(.arrow, '=>', 2)
			}
			if second == `=` {
				return lexer_operator(.eq, '==', 2)
			}
		}
		`!` {
			if second == `=` {
				return lexer_operator(.neq, '!=', 2)
			}
		}
		`<` {
			if second == `=` {
				return lexer_operator(.lte, '<=', 2)
			}
			if second == `<` {
				return lexer_operator(.shift_left, '<<', 2)
			}
		}
		`>` {
			if second == `=` {
				return lexer_operator(.gte, '>=', 2)
			}
			if second == `>` {
				return lexer_operator(.shift_right, '>>', 2)
			}
		}
		`&` {
			if second == `&` {
				return lexer_operator(.and_and, '&&', 2)
			}
			if second == `=` {
				return lexer_operator(.amp_assign, '&=', 2)
			}
		}
		`|` {
			if second == `|` {
				return lexer_operator(.or_or, '||', 2)
			}
			if second == `=` {
				return lexer_operator(.pipe_assign, '|=', 2)
			}
		}
		`?` {
			if second == `?` {
				return lexer_operator(.question_question, '??', 2)
			}
			if second == `.` {
				return lexer_operator(.question_dot, '?.', 2)
			}
		}
		`+` {
			if second == `+` {
				return lexer_operator(.plus_plus, '++', 2)
			}
			if second == `=` {
				return lexer_operator(.plus_assign, '+=', 2)
			}
		}
		`-` {
			if second == `-` {
				return lexer_operator(.minus_minus, '--', 2)
			}
			if second == `=` {
				return lexer_operator(.minus_assign, '-=', 2)
			}
		}
		`*` {
			if second == `*` {
				return lexer_operator(.star_star, '**', 2)
			}
			if second == `=` {
				return lexer_operator(.star_assign, '*=', 2)
			}
		}
		`/` {
			if second == `=` {
				return lexer_operator(.slash_assign, '/=', 2)
			}
		}
		`^` {
			if second == `=` {
				return lexer_operator(.caret_assign, '^=', 2)
			}
		}
		else {}
	}

	return none
}

fn lexer_operator(kind TokenKind, lit string, width int) LexerOperator {
	return LexerOperator{
		kind:  kind
		lit:   lit
		width: width
	}
}
