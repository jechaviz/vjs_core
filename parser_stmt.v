module veloscript_core

fn (mut p Parser) parse_stmt() !Stmt {
	if p.match_kind(.semicolon) {
		return Stmt{
			kind: .block
		}
	}
	if p.check_name('async') && p.check_next_name('function') {
		p.advance()
		p.advance()
		mode := if p.match_kind(.star) { 'async_generator' } else { 'async' }
		name := p.consume(.name, 'async function name')!.lit
		params := p.parse_params()!
		return Stmt{
			kind:     .func_decl
			mode:     mode
			name:     name
			params:   params.names
			defaults: params.defaults
			rest:     params.rest
			body:     with_param_prologue(p.parse_block()!, params)
		}
	}
	if p.match_name('function') {
		mode := if p.match_kind(.star) { 'generator' } else { '' }
		name := p.consume(.name, 'function name')!.lit
		params := p.parse_params()!
		return Stmt{
			kind:     .func_decl
			mode:     mode
			name:     name
			params:   params.names
			defaults: params.defaults
			rest:     params.rest
			body:     with_param_prologue(p.parse_block()!, params)
		}
	}
	if p.match_name('class') {
		return p.parse_class_stmt()
	}
	if p.match_name('export') {
		return p.parse_export_stmt()
	}
	if p.check_name('import') && p.is_import_declaration_start() {
		p.advance()
		return p.parse_import_stmt()
	}
	if p.check_name('await') && p.check_next_name('using') {
		p.advance()
		p.advance()
		return p.parse_var_decl_after_keyword('await_using')
	}
	if p.match_name('return') {
		return p.parse_return_stmt()
	}
	if p.match_name('yield') {
		return p.parse_yield_stmt()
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
	if p.match_name('throw') {
		return Stmt{
			kind:  .throw_stmt
			value: p.parse_expr()!
		}
	}
	if p.match_name('try') {
		return p.parse_try_stmt()
	}
	if p.match_name('if') {
		return p.parse_if_stmt()
	}
	if p.match_name('while') {
		return p.parse_while_stmt()
	}
	if p.match_name('with') {
		return p.parse_with_stmt()
	}
	if p.match_name('do') {
		return p.parse_do_while_stmt()
	}
	if p.match_name('for') {
		if p.match_name('await') {
			return p.parse_for_await_stmt()
		}
		return p.parse_for_stmt()
	}
	if p.match_name('switch') {
		return p.parse_switch_stmt()
	}
	if p.match_kind(.lbrace) {
		return Stmt{
			kind: .block
			body: p.parse_block_after_open()!
		}
	}
	if p.check(.name) && p.check_next_kind(.colon) {
		p.advance()
		p.advance()
		return p.parse_stmt()
	}
	if p.check_name('const') || p.check_name('let') || p.check_name('var') || p.check_name('using') {
		mode := p.advance().lit
		return p.parse_var_decl_after_keyword(mode)
	}
	return p.parse_expr_stmt()
}

fn (mut p Parser) parse_yield_stmt() !Stmt {
	if p.match_kind(.star) {
		return Stmt{
			kind:  .yield_stmt
			mode:  'delegate'
			value: p.parse_expr()!
		}
	}
	if p.check(.semicolon) || p.check(.rbrace) {
		return Stmt{
			kind: .yield_stmt
		}
	}
	return Stmt{
		kind:  .yield_stmt
		value: p.parse_expr()!
	}
}

fn (mut p Parser) parse_return_stmt() !Stmt {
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

fn (mut p Parser) parse_if_stmt() !Stmt {
	p.consume(.lparen, '(')!
	condition := p.parse_expr()!
	p.consume(.rparen, ')')!
	body := p.parse_stmt_body()!
	else_body := if p.match_name('else') { p.parse_else_body()! } else { []Stmt{} }
	return Stmt{
		kind:      .if_stmt
		value:     condition
		body:      body
		else_body: else_body
	}
}

fn (mut p Parser) parse_while_stmt() !Stmt {
	p.consume(.lparen, '(')!
	condition := p.parse_expr()!
	p.consume(.rparen, ')')!
	return Stmt{
		kind:  .while_stmt
		value: condition
		body:  p.parse_stmt_body()!
	}
}

fn (mut p Parser) parse_do_while_stmt() !Stmt {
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

fn (mut p Parser) parse_expr_stmt() !Stmt {
	mut expr := p.parse_expr()!
	if p.check(.comma) {
		mut args := [expr]
		for p.match_kind(.comma) {
			args << p.parse_expr()!
		}
		expr = Expr{
			kind: .group
			args: args
		}
	}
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
		kind:  .expr
		value: Expr{
			kind:  .assignment
			value: '${op}='
			args:  [target, literal('1')]
		}
	}
}

fn (mut p Parser) parse_var_decl_after_keyword(mode string) !Stmt {
	if p.match_kind(.lbrace) {
		target := p.parse_object()!
		p.consume(.assign, '=')!
		return Stmt{
			kind:   .destructuring_decl
			mode:   mode
			target: target
			value:  p.parse_expr()!
		}
	}
	if p.match_kind(.lbracket) {
		target := p.parse_array()!
		p.consume(.assign, '=')!
		return Stmt{
			kind:   .destructuring_decl
			mode:   mode
			target: target
			value:  p.parse_expr()!
		}
	}
	name := p.consume(.name, 'variable name')!.lit
	mut decls := [
		Stmt{
			kind:  .var_decl
			mode:  mode
			name:  name
			value: if p.match_kind(.assign) { p.parse_expr()! } else { Expr{} }
		},
	]
	for p.match_kind(.comma) {
		next_name := p.consume(.name, 'variable name')!.lit
		decls << Stmt{
			kind:  .var_decl
			mode:  mode
			name:  next_name
			value: if p.match_kind(.assign) { p.parse_expr()! } else { Expr{} }
		}
	}
	if decls.len == 1 {
		return decls[0]
	}
	return Stmt{
		kind: .block
		mode: 'decl_list'
		body: decls
	}
}

fn (mut p Parser) parse_else_body() ![]Stmt {
	if p.match_name('if') {
		return [p.parse_if_stmt()!]
	}
	return p.parse_stmt_body()
}

fn (mut p Parser) parse_stmt_body() ![]Stmt {
	if p.match_kind(.lbrace) {
		return p.parse_block_after_open()
	}
	stmt := p.parse_stmt()!
	p.match_kind(.semicolon)
	return [stmt]
}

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
		p.advance()
		name := p.consume(.name, 'async iteration binding')!.lit
		if !p.match_name('of') {
			return error('for await supports only of iteration at ${p.peek().pos}')
		}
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

fn (mut p Parser) parse_switch_stmt() !Stmt {
	p.consume(.lparen, '(')!
	value := p.parse_expr()!
	p.consume(.rparen, ')')!
	p.consume(.lbrace, '{')!
	mut cases := []SwitchCase{}
	for !p.check(.rbrace) && !p.check(.eof) {
		if p.match_kind(.semicolon) {
			continue
		}
		if p.match_name('case') {
			test := p.parse_expr()!
			p.consume(.colon, ':')!
			cases << SwitchCase{
				test: test
				body: p.parse_switch_case_body()!
			}
			continue
		}
		if p.match_name('default') {
			p.consume(.colon, ':')!
			cases << SwitchCase{
				is_default: true
				body:       p.parse_switch_case_body()!
			}
			continue
		}
		return error('expected case or default at ${p.peek().pos}')
	}
	p.consume(.rbrace, '}')!
	return Stmt{
		kind:  .switch_stmt
		value: value
		cases: cases
	}
}

fn (mut p Parser) parse_switch_case_body() ![]Stmt {
	mut body := []Stmt{}
	for !p.check(.rbrace) && !p.check(.eof) && !p.check_name('case') && !p.check_name('default') {
		if p.match_kind(.semicolon) {
			continue
		}
		body << p.parse_stmt()!
		p.match_kind(.semicolon)
	}
	return body
}

fn (mut p Parser) parse_try_stmt() !Stmt {
	body := p.parse_block()!
	mut catch_name := ''
	mut catch_target := Expr{}
	mut catch_body := []Stmt{}
	mut finally_body := []Stmt{}
	mut has_catch := false
	if p.match_name('catch') {
		has_catch = true
		if p.match_kind(.lparen) {
			if p.check(.lbrace) || p.check(.lbracket) {
				catch_target = p.parse_binding_pattern()!
			} else {
				catch_name = p.consume(.name, 'catch binding')!.lit
			}
			p.consume(.rparen, ')')!
		}
		catch_body = p.parse_block()!
	}
	if p.match_name('finally') {
		finally_body = p.parse_block()!
	}
	if !has_catch && finally_body.len == 0 {
		return error('expected catch or finally after try at ${p.peek().pos}')
	}
	return Stmt{
		kind:      .try_stmt
		name:      catch_name
		mode:      if has_catch { 'catch' } else { '' }
		target:    catch_target
		body:      body
		else_body: catch_body
		post:      finally_body
	}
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
