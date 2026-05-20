module veloscript_core

pub enum TokenKind {
	eof
	name
	number
	str
	lparen
	rparen
	lbrace
	rbrace
	lbracket
	rbracket
	dot
	comma
	colon
	semicolon
	assign
	bang
	plus
	minus
	star
	slash
	percent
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
