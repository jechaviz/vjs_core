module veloscript_core

fn (mut p Parser) parse_expr() !Expr {
	return p.parse_arrow()
}

fn (mut p Parser) parse_arrow() !Expr {
	if p.is_async_identifier_arrow() {
		start := p.peek().pos
		p.advance()
		params := [p.advance().lit]
		p.consume(.arrow, '=>')!
		return p.parse_arrow_body_with_value(params, [Expr{}], '', []Stmt{},
			'__async_arrow_function__', start)
	}
	if p.is_async_parenthesized_arrow() {
		start := p.peek().pos
		p.advance()
		p.consume(.lparen, '(')!
		params := p.parse_params_after_open()!
		p.consume(.arrow, '=>')!
		return p.parse_arrow_body_with_value(params.names, params.defaults, params.rest,
			params.prologue, '__async_arrow_function__', start)
	}
	if p.check(.name) && p.check_next_kind(.arrow) {
		start := p.peek().pos
		params := [p.advance().lit]
		p.consume(.arrow, '=>')!
		return p.parse_arrow_body(params, [Expr{}], '', []Stmt{}, start)
	}
	if p.is_parenthesized_arrow() {
		return p.parse_parenthesized_arrow()
	}
	return p.parse_assignment()
}

fn (p Parser) is_async_identifier_arrow() bool {
	return p.check_name('async') && p.peek_at(1).kind == .name && p.peek_at(2).kind == .arrow
}

fn (p Parser) is_async_parenthesized_arrow() bool {
	if !p.check_name('async') || p.peek_at(1).kind != .lparen {
		return false
	}
	mut depth := 0
	for index := p.index + 1; index < p.tokens.len; index++ {
		if p.tokens[index].kind == .lparen {
			depth++
		} else if p.tokens[index].kind == .rparen {
			depth--
			if depth == 0 {
				return index + 1 < p.tokens.len && p.tokens[index + 1].kind == .arrow
			}
		}
	}
	return false
}

fn (mut p Parser) parse_parenthesized_arrow() !Expr {
	start := p.peek().pos
	p.consume(.lparen, '(')!
	params := p.parse_params_after_open()!
	p.consume(.arrow, '=>')!
	return p.parse_arrow_body(params.names, params.defaults, params.rest, params.prologue, start)
}

fn (mut p Parser) parse_arrow_body(params []string, defaults []Expr, rest string, prologue []Stmt, start int) !Expr {
	return p.parse_arrow_body_with_value(params, defaults, rest, prologue, '__arrow_function__',
		start)
}

fn (mut p Parser) parse_arrow_body_with_value(params []string, defaults []Expr, rest string, prologue []Stmt, value string, start int) !Expr {
	body := if p.match_kind(.lbrace) {
		with_param_prologue(p.parse_block_after_open()!, ParamList{ prologue: prologue })
	} else {
		with_param_prologue([
			Stmt{
				kind:  .return_stmt
				value: p.parse_expr()!
			},
		], ParamList{
			prologue: prologue
		})
	}
	return Expr{
		kind:     .literal
		value:    value
		params:   params
		defaults: defaults
		rest:     rest
		body:     body
		source:   p.source_from(start)
	}
}

fn (p Parser) is_parenthesized_arrow() bool {
	if !p.check(.lparen) {
		return false
	}
	mut depth := 0
	for index := p.index; index < p.tokens.len; index++ {
		if p.tokens[index].kind == .lparen {
			depth++
		} else if p.tokens[index].kind == .rparen {
			depth--
			if depth == 0 {
				return index + 1 < p.tokens.len && p.tokens[index + 1].kind == .arrow
			}
		}
	}
	return false
}

fn (mut p Parser) parse_assignment() !Expr {
	target := p.parse_conditional()!
	if p.match_kind(.assign) {
		return Expr{
			kind: .assignment
			args: [target, p.parse_arrow()!]
		}
	}
	if p.check(.plus_assign) || p.check(.minus_assign) || p.check(.star_assign)
		|| p.check(.star_star_assign) || p.check(.slash_assign) || p.check(.amp_assign)
		|| p.check(.pipe_assign) || p.check(.caret_assign) || p.check(.shift_left_assign)
		|| p.check(.shift_right_assign) || p.check(.shift_right_unsigned_assign) {
		op := p.advance().lit
		value := p.parse_arrow()!
		return Expr{
			kind:  .assignment
			value: op
			args:  [target, value]
		}
	}
	if p.check(.and_assign) || p.check(.or_assign) || p.check(.nullish_assign) {
		op := p.advance().lit
		value := p.parse_arrow()!
		return Expr{
			kind:  .assignment
			value: op
			args:  [target, value]
		}
	}
	return target
}

fn (mut p Parser) parse_conditional() !Expr {
	condition := p.parse_nullish()!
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

fn (mut p Parser) parse_nullish() !Expr {
	mut expr := p.parse_logical_or()!
	for p.check(.question_question) {
		op := p.advance().lit
		right := p.parse_logical_or()!
		expr = binary_expr(op, expr, right)
	}
	return expr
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
	mut expr := p.parse_bitwise_or()!
	for p.check(.and_and) {
		op := p.advance().lit
		right := p.parse_bitwise_or()!
		expr = binary_expr(op, expr, right)
	}
	return expr
}

fn (mut p Parser) parse_bitwise_or() !Expr {
	mut expr := p.parse_bitwise_xor()!
	for p.check(.pipe) {
		op := p.advance().lit
		right := p.parse_bitwise_xor()!
		expr = binary_expr(op, expr, right)
	}
	return expr
}

fn (mut p Parser) parse_bitwise_xor() !Expr {
	mut expr := p.parse_bitwise_and()!
	for p.check(.caret) {
		op := p.advance().lit
		right := p.parse_bitwise_and()!
		expr = binary_expr(op, expr, right)
	}
	return expr
}

fn (mut p Parser) parse_bitwise_and() !Expr {
	mut expr := p.parse_equality()!
	for p.check(.amp) {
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
	mut expr := p.parse_shift()!
	for p.check(.lt) || p.check(.lte) || p.check(.gt) || p.check(.gte)
		|| (p.allow_in && p.check_name('in')) || p.check_name('instanceof') {
		op := p.advance().lit
		right := p.parse_shift()!
		expr = binary_expr(op, expr, right)
	}
	return expr
}

fn (mut p Parser) parse_shift() !Expr {
	mut expr := p.parse_additive()!
	for p.check(.shift_left) || p.check(.shift_right) || p.check(.shift_right_unsigned) {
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
	mut expr := p.parse_exponentiation()!
	for p.check(.star) || p.check(.slash) || p.check(.percent) {
		op := p.advance().lit
		right := p.parse_exponentiation()!
		expr = binary_expr(op, expr, right)
	}
	return expr
}

fn (mut p Parser) parse_exponentiation() !Expr {
	mut expr := p.parse_unary()!
	if p.check(.star_star) {
		if expr.kind == .unary {
			return error('unparenthesized unary expression cannot be left operand of **')
		}
		op := p.advance().lit
		right := p.parse_exponentiation()!
		expr = binary_expr(op, expr, right)
	}
	return expr
}

fn (mut p Parser) parse_unary() !Expr {
	if p.allow_yield_expr && p.match_name('yield') {
		return p.parse_yield_expr()
	}
	if p.check_name('new') && p.check_next_kind(.dot) && p.peek_at(2).kind == .name
		&& p.peek_at(2).lit == 'target' {
		p.advance()
		p.advance()
		p.advance()
		return identifier(new_target_binding_name)
	}
	if p.match_name('new') {
		mut target := p.parse_new_member_target()!
		if p.match_kind(.lparen) {
			args := p.parse_args()!
			mut call_args := [target]
			call_args << args
			target = Expr{
				kind: .call
				args: call_args
			}
		}
		return p.parse_postfix(Expr{
			kind: .new_expr
			args: [target]
		})!
	}
	if p.match_name('typeof') || p.match_name('void') || p.match_name('delete') {
		op := p.previous().lit
		return Expr{
			kind:  .unary
			value: op
			args:  [p.parse_unary()!]
		}
	}
	if p.match_name('await') {
		return Expr{
			kind:  .unary
			value: 'await'
			args:  [p.parse_unary()!]
		}
	}
	if p.match_kind(.plus_plus) {
		return Expr{
			kind:  .assignment
			value: '+='
			args:  [p.parse_unary()!, literal('1')]
		}
	}
	if p.match_kind(.minus_minus) {
		return Expr{
			kind:  .assignment
			value: '-='
			args:  [p.parse_unary()!, literal('1')]
		}
	}
	if p.check(.bang) || p.check(.minus) || p.check(.plus) || p.check(.tilde) {
		op := p.advance().lit
		return Expr{
			kind:  .unary
			value: op
			args:  [p.parse_unary()!]
		}
	}
	return p.parse_primary()
}

fn (mut p Parser) parse_yield_expr() !Expr {
	if p.match_kind(.star) {
		return Expr{
			kind:  .yield_expr
			value: 'delegate'
			args:  [p.parse_assignment()!]
		}
	}
	if p.yield_expr_has_no_operand() {
		return Expr{
			kind: .yield_expr
		}
	}
	return Expr{
		kind: .yield_expr
		args: [p.parse_assignment()!]
	}
}

fn (p Parser) yield_expr_has_no_operand() bool {
	return p.check(.semicolon) || p.check(.rbrace) || p.check(.rparen) || p.check(.rbracket)
		|| p.check(.comma) || p.check(.colon) || p.check(.eof)
}

fn (mut p Parser) parse_new_member_target() !Expr {
	mut expr := p.parse_primary_atom()!
	for {
		if p.match_kind(.dot) {
			name := p.parse_property_name('member name')!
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
		break
	}
	return expr
}

fn binary_expr(op string, left Expr, right Expr) Expr {
	return Expr{
		kind:  .binary
		value: op
		args:  [left, right]
	}
}
