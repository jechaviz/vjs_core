module veloscript_core

pub enum TokenKind {
	eof
	name
	number
	str
	template
	regexp
	lparen
	rparen
	lbrace
	rbrace
	lbracket
	rbracket
	dot
	hash
	ellipsis
	comma
	colon
	question
	question_dot
	question_question
	semicolon
	assign
	plus_assign
	minus_assign
	star_assign
	star_star_assign
	slash_assign
	and_assign
	or_assign
	nullish_assign
	amp_assign
	pipe_assign
	caret_assign
	shift_left_assign
	shift_right_assign
	shift_right_unsigned_assign
	bang
	plus
	plus_plus
	minus
	minus_minus
	star
	star_star
	slash
	percent
	amp
	pipe
	caret
	tilde
	shift_left
	shift_right
	shift_right_unsigned
	lt
	lte
	gt
	gte
	eq
	strict_eq
	neq
	strict_neq
	and_and
	or_or
	arrow
}

pub struct Token {
pub:
	kind TokenKind
	lit  string
	pos  int
}

pub fn token(kind TokenKind, lit string, pos int) Token {
	return Token{
		kind: kind
		lit:  lit
		pos:  pos
	}
}
