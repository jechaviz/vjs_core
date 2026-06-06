module veloscript_core

struct Parser {
	tokens []Token
	source string
mut:
	index            int
	allow_in         bool = true
	allow_yield_expr bool
}

pub fn parse(source string) !Program {
	return parse_tokens_with_source(lex(source)!, source)
}

pub fn parse_tokens(tokens []Token) !Program {
	return parse_tokens_with_source(tokens, '')
}

fn parse_tokens_with_source(tokens []Token, source string) !Program {
	mut parser := Parser{
		tokens: tokens
		source: source
	}
	mut stmts := []Stmt{}
	for !parser.check(.eof) {
		if parser.match_kind(.semicolon) {
			continue
		}
		stmts << parser.parse_stmt()!
		parser.match_kind(.semicolon)
	}
	return Program{
		stmts: stmts
	}
}

fn (p Parser) source_from(start int) string {
	return p.source_between(start, p.previous_end())
}

fn (p Parser) source_between(start int, end int) string {
	if p.source == '' || start < 0 || end < start || end > p.source.len {
		return ''
	}
	return p.source[start..end]
}

fn (p Parser) previous_end() int {
	return token_source_end(p.previous())
}

fn token_source_end(tok Token) int {
	return tok.pos + token_source_width(tok)
}

fn token_source_width(tok Token) int {
	return match tok.kind {
		.lparen, .rparen, .lbrace, .rbrace, .lbracket, .rbracket, .dot, .hash, .comma, .colon,
		.question, .semicolon, .assign, .bang, .plus, .minus, .star, .slash, .percent, .amp, .pipe,
		.caret, .tilde, .lt, .gt {
			1
		}
		else {
			tok.lit.len
		}
	}
}

fn (mut p Parser) match_name(name string) bool {
	if p.check(.name) && p.peek().lit == name {
		p.advance()
		return true
	}
	return false
}

fn (mut p Parser) match_kind(kind TokenKind) bool {
	if p.check(kind) {
		p.advance()
		return true
	}
	return false
}

fn (p Parser) check(kind TokenKind) bool {
	return p.peek().kind == kind
}

fn (p Parser) check_name(name string) bool {
	return p.check(.name) && p.peek().lit == name
}

fn (p Parser) check_next_name(name string) bool {
	return p.peek_next().kind == .name && p.peek_next().lit == name
}

fn (p Parser) check_next_kind(kind TokenKind) bool {
	return p.peek_next().kind == kind
}

fn (p Parser) peek() Token {
	if p.index >= p.tokens.len {
		return token(.eof, '', 0)
	}
	return p.tokens[p.index]
}

fn (p Parser) peek_next() Token {
	next := p.index + 1
	if next >= p.tokens.len {
		return token(.eof, '', 0)
	}
	return p.tokens[next]
}

fn (p Parser) peek_at(offset int) Token {
	index := p.index + offset
	if index >= p.tokens.len {
		return token(.eof, '', 0)
	}
	return p.tokens[index]
}

fn (p Parser) previous() Token {
	return p.tokens[p.index - 1]
}

fn (mut p Parser) advance() Token {
	if !p.check(.eof) {
		p.index++
	}
	return p.previous()
}

fn (mut p Parser) consume(kind TokenKind, expected string) !Token {
	if p.check(kind) {
		return p.advance()
	}
	return error('expected ${expected} at ${p.peek().pos}')
}

fn (mut p Parser) parse_function_block_with_yield(allow_yield_expr bool) ![]Stmt {
	previous := p.allow_yield_expr
	p.allow_yield_expr = allow_yield_expr
	body := p.parse_block() or {
		p.allow_yield_expr = previous
		return err
	}
	p.allow_yield_expr = previous
	return body
}
