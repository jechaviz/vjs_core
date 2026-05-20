module veloscript_core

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
	for p.check(.lt) || p.check(.lte) || p.check(.gt) || p.check(.gte) || p.check_name('in') {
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
	if p.match_name('new') {
		return Expr{
			kind: .new_expr
			args: [p.parse_unary()!]
		}
	}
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

fn binary_expr(op string, left Expr, right Expr) Expr {
	return Expr{
		kind:  .binary
		value: op
		args:  [left, right]
	}
}
