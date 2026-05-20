module veloscript_core

struct Parser {
	tokens []Token
mut:
	index int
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

fn (mut p Parser) parse_stmt() !Stmt {
	if p.match_name('function') {
		name := p.consume(.name, 'function name')!.lit
		params := p.parse_params()!
		return Stmt{
			kind:   .func_decl
			name:   name
			params: params
			body:   p.parse_block()!
		}
	}
	if p.match_name('return') {
		if p.check(.semicolon) || p.check(.rbrace) {
			return Stmt{
				kind: .return_stmt
			}
		}
		return Stmt{
			kind:  .return_stmt
			value: p.parse_expr()!
		}
	}
	if p.match_name('break') {
		return Stmt{
			kind: .break_stmt
		}
	}
	if p.match_name('continue') {
		return Stmt{
			kind: .continue_stmt
		}
	}
	if p.match_name('if') {
		p.consume(.lparen, '(')!
		condition := p.parse_expr()!
		p.consume(.rparen, ')')!
		body := p.parse_block()!
		else_body := if p.match_name('else') { p.parse_else_body()! } else { []Stmt{} }
		return Stmt{
			kind:      .if_stmt
			value:     condition
			body:      body
			else_body: else_body
		}
	}
	if p.match_name('while') {
		p.consume(.lparen, '(')!
		condition := p.parse_expr()!
		p.consume(.rparen, ')')!
		return Stmt{
			kind:  .while_stmt
			value: condition
			body:  p.parse_block()!
		}
	}
	if p.match_name('do') {
		body := p.parse_block()!
		if !p.match_name('while') {
			return error('expected while after do block at ${p.peek().pos}')
		}
		p.consume(.lparen, '(')!
		condition := p.parse_expr()!
		p.consume(.rparen, ')')!
		return Stmt{
			kind:  .do_while_stmt
			value: condition
			body:  body
		}
	}
	if p.match_name('for') {
		return p.parse_for_stmt()
	}
	if p.match_kind(.lbrace) {
		return Stmt{
			kind: .block
			body: p.parse_block_after_open()!
		}
	}
	if p.match_name('const') || p.match_name('let') || p.match_name('var') {
		return p.parse_var_decl_after_keyword()
	}
	return p.parse_expr_stmt()
}

fn (mut p Parser) parse_expr_stmt() !Stmt {
	expr := p.parse_expr()!
	if p.match_kind(.plus_plus) {
		return update_stmt(expr, '+')
	}
	if p.match_kind(.minus_minus) {
		return update_stmt(expr, '-')
	}
	return Stmt{
		kind:  .expr
		value: expr
	}
}

fn update_stmt(target Expr, op string) Stmt {
	return Stmt{
		kind:   .assign
		target: target
		value:  binary_expr(op, target, literal('1'))
	}
}

fn (mut p Parser) parse_var_decl_after_keyword() !Stmt {
	name := p.consume(.name, 'variable name')!.lit
	p.consume(.assign, '=')!
	return Stmt{
		kind:  .var_decl
		name:  name
		value: p.parse_expr()!
	}
}

fn (mut p Parser) parse_else_body() ![]Stmt {
	if p.match_name('if') {
		p.consume(.lparen, '(')!
		condition := p.parse_expr()!
		p.consume(.rparen, ')')!
		body := p.parse_block()!
		else_body := if p.match_name('else') { p.parse_else_body()! } else { []Stmt{} }
		return [
			Stmt{
				kind:      .if_stmt
				value:     condition
				body:      body
				else_body: else_body
			},
		]
	}
	if p.match_kind(.lbrace) {
		return p.parse_block_after_open()
	}
	return [p.parse_stmt()!]
}

fn (mut p Parser) parse_for_stmt() !Stmt {
	p.consume(.lparen, '(')!
	init := if p.check(.semicolon) { []Stmt{} } else { p.parse_for_part()! }
	p.consume(.semicolon, ';')!
	condition := if p.check(.semicolon) { Expr{} } else { p.parse_expr()! }
	p.consume(.semicolon, ';')!
	post := if p.check(.rparen) { []Stmt{} } else { p.parse_for_part()! }
	p.consume(.rparen, ')')!
	return Stmt{
		kind:  .for_stmt
		value: condition
		init:  init
		post:  post
		body:  p.parse_block()!
	}
}

fn (mut p Parser) parse_for_part() ![]Stmt {
	if p.match_name('const') || p.match_name('let') || p.match_name('var') {
		return [p.parse_var_decl_after_keyword()!]
	}
	return [p.parse_expr_stmt()!]
}

fn (mut p Parser) parse_block() ![]Stmt {
	p.consume(.lbrace, '{')!
	return p.parse_block_after_open()
}

fn (mut p Parser) parse_block_after_open() ![]Stmt {
	mut body := []Stmt{}
	for !p.check(.rbrace) && !p.check(.eof) {
		if p.match_kind(.semicolon) {
			continue
		}
		body << p.parse_stmt()!
		p.match_kind(.semicolon)
	}
	p.consume(.rbrace, '}')!
	return body
}

fn (mut p Parser) parse_expr() !Expr {
	return p.parse_assignment()
}

fn (mut p Parser) parse_assignment() !Expr {
	target := p.parse_conditional()!
	if p.match_kind(.assign) {
		return Expr{
			kind: .assignment
			args: [target, p.parse_assignment()!]
		}
	}
	if p.check(.plus_assign) || p.check(.minus_assign) || p.check(.star_assign)
		|| p.check(.slash_assign) {
		op := p.advance().lit[..1]
		value := p.parse_assignment()!
		return Expr{
			kind: .assignment
			args: [target, binary_expr(op, target, value)]
		}
	}
	return target
}

fn (mut p Parser) parse_conditional() !Expr {
	condition := p.parse_logical_or()!
	if p.match_kind(.question) {
		then_expr := p.parse_expr()!
		p.consume(.colon, ':')!
		else_expr := p.parse_expr()!
		return Expr{
			kind: .conditional
			args: [condition, then_expr, else_expr]
		}
	}
	return condition
}

fn (mut p Parser) parse_logical_or() !Expr {
	mut expr := p.parse_logical_and()!
	for p.check(.or_or) {
		op := p.advance().lit
		right := p.parse_logical_and()!
		expr = binary_expr(op, expr, right)
	}
	return expr
}

fn (mut p Parser) parse_logical_and() !Expr {
	mut expr := p.parse_equality()!
	for p.check(.and_and) {
		op := p.advance().lit
		right := p.parse_equality()!
		expr = binary_expr(op, expr, right)
	}
	return expr
}

fn (mut p Parser) parse_equality() !Expr {
	mut expr := p.parse_comparison()!
	for p.check(.eq) || p.check(.strict_eq) || p.check(.neq) || p.check(.strict_neq) {
		op := p.advance().lit
		right := p.parse_comparison()!
		expr = binary_expr(op, expr, right)
	}
	return expr
}

fn (mut p Parser) parse_comparison() !Expr {
	mut expr := p.parse_additive()!
	for p.check(.lt) || p.check(.lte) || p.check(.gt) || p.check(.gte) {
		op := p.advance().lit
		right := p.parse_additive()!
		expr = binary_expr(op, expr, right)
	}
	return expr
}

fn (mut p Parser) parse_additive() !Expr {
	mut expr := p.parse_multiplicative()!
	for p.check(.plus) || p.check(.minus) {
		op := p.advance().lit
		right := p.parse_multiplicative()!
		expr = binary_expr(op, expr, right)
	}
	return expr
}

fn (mut p Parser) parse_multiplicative() !Expr {
	mut expr := p.parse_unary()!
	for p.check(.star) || p.check(.slash) || p.check(.percent) {
		op := p.advance().lit
		right := p.parse_unary()!
		expr = binary_expr(op, expr, right)
	}
	return expr
}

fn (mut p Parser) parse_unary() !Expr {
	if p.match_name('typeof') || p.match_name('void') || p.match_name('delete') {
		op := p.previous().lit
		return Expr{
			kind:  .unary
			value: op
			args:  [p.parse_unary()!]
		}
	}
	if p.check(.bang) || p.check(.minus) || p.check(.plus) {
		op := p.advance().lit
		return Expr{
			kind:  .unary
			value: op
			args:  [p.parse_unary()!]
		}
	}
	return p.parse_primary()
}

fn (mut p Parser) parse_primary() !Expr {
	mut expr := Expr{}
	if p.match_kind(.str) {
		expr = literal('__str__:${p.previous().lit}')
	} else if p.match_kind(.number) {
		expr = literal(p.previous().lit)
	} else if p.match_kind(.lbrace) {
		expr = p.parse_object()!
	} else if p.match_kind(.lbracket) {
		expr = p.parse_array()!
	} else if p.match_name('function') {
		params := p.parse_params()!
		expr = Expr{
			kind:   .literal
			value:  '__function__'
			params: params
			body:   p.parse_block()!
		}
	} else if p.match_kind(.name) {
		expr = identifier(p.previous().lit)
	} else if p.match_kind(.lparen) {
		expr = p.parse_expr()!
		p.consume(.rparen, ')')!
	} else {
		return error('expected expression at ${p.peek().pos}')
	}
	return p.parse_postfix(expr)!
}

fn (mut p Parser) parse_postfix(base Expr) !Expr {
	mut expr := base
	for {
		if p.match_kind(.dot) {
			name := p.consume(.name, 'member name')!.lit
			expr = Expr{
				kind:  .member
				value: name
				args:  [expr]
			}
			continue
		}
		if p.match_kind(.lbracket) {
			key := p.parse_expr()!
			p.consume(.rbracket, ']')!
			expr = Expr{
				kind: .index
				args: [expr, key]
			}
			continue
		}
		if p.match_kind(.lparen) {
			args := p.parse_args()!
			mut call_args := [expr]
			call_args << args
			expr = Expr{
				kind: .call
				args: call_args
			}
			continue
		}
		break
	}
	return expr
}

fn (mut p Parser) parse_params() ![]string {
	p.consume(.lparen, '(')!
	mut params := []string{}
	if p.match_kind(.rparen) {
		return params
	}
	for {
		params << p.consume(.name, 'parameter name')!.lit
		if p.match_kind(.rparen) {
			break
		}
		p.consume(.comma, ',')!
	}
	return params
}

fn (mut p Parser) parse_args() ![]Expr {
	mut args := []Expr{}
	if p.match_kind(.rparen) {
		return args
	}
	for {
		args << p.parse_expr()!
		if p.match_kind(.rparen) {
			break
		}
		p.consume(.comma, ',')!
	}
	return args
}

fn (mut p Parser) parse_object() !Expr {
	mut keys := []string{}
	mut values := []Expr{}
	if p.match_kind(.rbrace) {
		return Expr{
			kind: .object
		}
	}
	for {
		key := if p.match_kind(.str) {
			p.previous().lit
		} else {
			p.consume(.name, 'object key')!.lit
		}
		p.consume(.colon, ':')!
		keys << key
		values << p.parse_expr()!
		if p.match_kind(.rbrace) {
			break
		}
		p.consume(.comma, ',')!
	}
	return Expr{
		kind: .object
		keys: keys
		args: values
	}
}

fn (mut p Parser) parse_array() !Expr {
	mut values := []Expr{}
	if p.match_kind(.rbracket) {
		return Expr{
			kind: .array
		}
	}
	for {
		values << p.parse_expr()!
		if p.match_kind(.rbracket) {
			break
		}
		p.consume(.comma, ',')!
	}
	return Expr{
		kind: .array
		args: values
	}
}

fn binary_expr(op string, left Expr, right Expr) Expr {
	return Expr{
		kind:  .binary
		value: op
		args:  [left, right]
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

fn (p Parser) peek() Token {
	if p.index >= p.tokens.len {
		return token(.eof, '', 0)
	}
	return p.tokens[p.index]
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
