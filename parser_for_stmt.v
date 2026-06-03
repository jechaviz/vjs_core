module veloscript_core

fn (mut p Parser) parse_for_stmt() !Stmt {
	p.consume(.lparen, '(')!
	mut init := []Stmt{}
	if p.check_name('const') || p.check_name('let') || p.check_name('var') {
		mode := p.advance().lit
		if p.check(.lbrace) || p.check(.lbracket) {
			target := p.parse_binding_pattern()!
			if p.check_name('in') || p.check_name('of') {
				return p.parse_for_each_after_pattern(target, true)
			}
			p.consume(.assign, '=')!
			init = [
				Stmt{
					kind:    .destructuring_decl
					mode:    mode
					target:  target
					value:   p.parse_expr()!
					declare: true
				},
			]
		} else {
			name := p.consume(.name, 'iteration binding')!.lit
			if p.check_name('in') || p.check_name('of') {
				if mode == 'var' {
					return p.parse_for_each_after_binding_with_init(name, false, [
						Stmt{
							kind: .var_decl
							mode: mode
							name: name
						},
					])
				}
				return p.parse_for_each_after_binding(name, mode != 'var')
			}
			value := if p.match_kind(.assign) { p.parse_expr_without_in()! } else { Expr{} }
			if p.check_name('in') || p.check_name('of') {
				return p.parse_for_each_after_binding_with_init(name, mode != 'var', [
					Stmt{
						kind:  .var_decl
						mode:  mode
						name:  name
						value: value
					},
				])
			}
			init = [
				Stmt{
					kind:  .var_decl
					mode:  mode
					name:  name
					value: value
				},
			]
		}
	} else if p.check(.lbrace) || p.check(.lbracket) {
		target := p.parse_binding_pattern()!
		if p.check_name('in') || p.check_name('of') {
			return p.parse_for_each_after_pattern(target, false)
		}
		p.consume(.assign, '=')!
		init = [
			Stmt{
				kind:   .assign
				target: target
				value:  p.parse_expr()!
			},
		]
	} else if p.check(.name) && (p.check_next_name('in') || p.check_next_name('of')) {
		name := p.advance().lit
		return p.parse_for_each_after_binding(name, false)
	} else {
		if !p.check(.semicolon) {
			checkpoint := p.index
			target := p.parse_for_each_target_expr()!
			if p.check_name('in') || p.check_name('of') {
				return p.parse_for_each_after_pattern(target, false)
			}
			p.index = checkpoint
		}
		init = if p.check(.semicolon) { []Stmt{} } else { p.parse_for_part()! }
	}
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
		body:  p.parse_stmt_body()!
	}
}

fn (mut p Parser) parse_for_await_stmt() !Stmt {
	p.consume(.lparen, '(')!
	if p.check_name('const') || p.check_name('let') || p.check_name('var') {
		mode := p.advance().lit
		if p.check(.lbrace) || p.check(.lbracket) {
			target := p.parse_binding_pattern()!
			if !p.match_name('of') {
				return error('for await supports only of iteration at ${p.peek().pos}')
			}
			value := p.parse_expr()!
			p.consume(.rparen, ')')!
			return Stmt{
				kind:    .for_each_stmt
				mode:    'await_of'
				value:   value
				body:    p.parse_stmt_body()!
				target:  target
				declare: mode != 'var'
			}
		}
		name := p.consume(.name, 'async iteration binding')!.lit
		if !p.match_name('of') {
			return error('for await supports only of iteration at ${p.peek().pos}')
		}
		value := p.parse_expr()!
		p.consume(.rparen, ')')!
		return Stmt{
			kind:    .for_each_stmt
			name:    name
			mode:    'await_of'
			value:   value
			body:    p.parse_stmt_body()!
			declare: mode != 'var'
		}
	}
	if p.check(.lbrace) || p.check(.lbracket) {
		target := p.parse_binding_pattern()!
		if !p.match_name('of') {
			return error('for await supports only of iteration at ${p.peek().pos}')
		}
		value := p.parse_expr()!
		p.consume(.rparen, ')')!
		return Stmt{
			kind:   .for_each_stmt
			mode:   'await_of'
			value:  value
			body:   p.parse_stmt_body()!
			target: target
		}
	}
	if p.check(.name) && p.check_next_name('of') {
		name := p.advance().lit
		p.advance()
		value := p.parse_expr()!
		p.consume(.rparen, ')')!
		return Stmt{
			kind:  .for_each_stmt
			name:  name
			mode:  'await_of'
			value: value
			body:  p.parse_stmt_body()!
		}
	}
	return error('for await supports simple of iteration at ${p.peek().pos}')
}

fn (mut p Parser) parse_for_each_after_binding(name string, declare bool) !Stmt {
	return p.parse_for_each_after_binding_with_init(name, declare, [])
}

fn (mut p Parser) parse_for_each_after_binding_with_init(name string, declare bool, init []Stmt) !Stmt {
	mode := p.advance().lit
	value, side_effects := p.parse_for_each_value()!
	p.consume(.rparen, ')')!
	stmt := Stmt{
		kind:    .for_each_stmt
		name:    name
		mode:    mode
		value:   value
		body:    p.parse_stmt_body()!
		declare: declare
	}
	if init.len == 0 && side_effects.len == 0 {
		return stmt
	}
	mut body := init.clone()
	body << side_effects
	body << stmt
	return Stmt{
		kind: .block
		body: body
	}
}

fn (mut p Parser) parse_for_each_after_pattern(target Expr, declare bool) !Stmt {
	mode := p.advance().lit
	value := p.parse_expr()!
	p.consume(.rparen, ')')!
	return Stmt{
		kind:    .for_each_stmt
		mode:    mode
		value:   value
		body:    p.parse_stmt_body()!
		target:  target
		declare: declare
	}
}

fn (mut p Parser) parse_for_each_target_expr() !Expr {
	return p.parse_unary()
}

fn (mut p Parser) parse_expr_without_in() !Expr {
	saved := p.allow_in
	p.allow_in = false
	expr := p.parse_expr()!
	p.allow_in = saved
	return expr
}

fn (mut p Parser) parse_for_each_value() !(Expr, []Stmt) {
	mut value := p.parse_expr()!
	mut side_effects := []Stmt{}
	for p.match_kind(.comma) {
		side_effects << Stmt{
			kind:  .expr
			value: value
		}
		value = p.parse_expr()!
	}
	return value, side_effects
}

fn (mut p Parser) parse_binding_pattern() !Expr {
	if p.match_kind(.lbrace) {
		return p.parse_object()
	}
	if p.match_kind(.lbracket) {
		return p.parse_array()
	}
	return error('expected binding pattern at ${p.peek().pos}')
}

fn (mut p Parser) parse_for_part() ![]Stmt {
	if p.check_name('const') || p.check_name('let') || p.check_name('var') {
		mode := p.advance().lit
		return [p.parse_var_decl_after_keyword(mode)!]
	}
	return [p.parse_expr_stmt()!]
}
