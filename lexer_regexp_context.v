module veloscript_core

fn lexer_template_prefix_allows_regexp(ch u8) bool {
	match ch {
		`(`, `{`, `[`, `,`, `:`, `?`, `=`, `!`, `&`, `|`, `;` {
			return true
		}
		else {
			return false
		}
	}
}

fn lexer_name_allows_regexp(lit string) bool {
	match lit {
		'return', 'throw', 'case', 'delete', 'typeof', 'void', 'in', 'instanceof', 'else', 'do',
		'yield', 'await' {
			return true
		}
		else {
			return false
		}
	}
}

fn lexer_kind_allows_regexp(kind TokenKind) bool {
	match kind {
		.lparen, .lbrace, .lbracket, .comma, .colon, .question, .semicolon, .assign, .plus_assign,
		.minus_assign, .star_assign, .star_star_assign, .slash_assign, .and_assign, .or_assign,
		.nullish_assign, .amp_assign, .pipe_assign, .caret_assign, .shift_left_assign,
		.shift_right_assign, .shift_right_unsigned_assign, .bang, .plus, .minus, .star, .star_star,
		.slash, .percent, .amp, .pipe, .caret, .tilde, .shift_left, .shift_right,
		.shift_right_unsigned, .lt, .lte, .gte, .gt, .eq, .strict_eq, .neq, .strict_neq, .and_and,
		.or_or, .arrow, .question_question {
			return true
		}
		else {
			return false
		}
	}
}
