module veloscript_core

struct Parser {
	tokens []Token
mut:
	index    int
	allow_in bool = true
}

pub fn parse(source string) !Program {
	return parse_tokens(lex(source)!)
}

pub fn parse_tokens(tokens []Token) !Program {
	mut parser := Parser{
		tokens: tokens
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
