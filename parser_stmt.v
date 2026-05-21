module veloscript_core

fn (mut p Parser) parse_stmt() !Stmt {
	if p.check_name('async') && p.check_next_name('function') {
		p.advance()
		p.advance()
		if p.match_kind(.star) {
			return error('async generators are not supported at ${p.peek().pos}')
		}
		name := p.consume(.name, 'async function name')!.lit
		params := p.parse_params()!
		return Stmt{
			kind:     .func_decl
			mode:     'async'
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
	if p.check_name('const') || p.check_name('let') || p.check_name('var') {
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
	body := p.parse_block()!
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
		body:  p.parse_block()!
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
	if !p.match_kind(.assign) {
		return Stmt{
			kind:  .var_decl
			mode:  mode
			name:  name
			value: Expr{}
		}
	}
	return Stmt{
		kind:  .var_decl
		mode:  mode
		name:  name
		value: p.parse_expr()!
	}
}

fn (mut p Parser) parse_else_body() ![]Stmt {
	if p.match_name('if') {
		return [p.parse_if_stmt()!]
	}
	if p.match_kind(.lbrace) {
		return p.parse_block_after_open()
	}
	return [p.parse_stmt()!]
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
				return p.parse_for_each_after_binding(name)
			}
			p.consume(.assign, '=')!
			init = [
				Stmt{
					kind:  .var_decl
					mode:  mode
					name:  name
					value: p.parse_expr()!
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
		return p.parse_for_each_after_binding(name)
	} else {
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
		body:  p.parse_block()!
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
			body:  p.parse_block()!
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
			body:  p.parse_block()!
		}
	}
	return error('for await supports simple of iteration at ${p.peek().pos}')
}

fn (mut p Parser) parse_for_each_after_binding(name string) !Stmt {
	mode := p.advance().lit
	value := p.parse_expr()!
	p.consume(.rparen, ')')!
	return Stmt{
		kind:  .for_each_stmt
		name:  name
		mode:  mode
		value: value
		body:  p.parse_block()!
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
		body:    p.parse_block()!
		target:  target
		declare: declare
	}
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

fn (mut p Parser) parse_class_stmt() !Stmt {
	name := p.consume(.name, 'class name')!.lit
	parent := if p.match_name('extends') {
		identifier(p.consume(.name, 'parent class name')!.lit)
	} else {
		Expr{}
	}
	p.consume(.lbrace, '{')!
	mut constructor_params := ParamList{}
	mut constructor_body := []Stmt{}
	mut methods := []ClassMethod{}
	mut fields := []ClassField{}
	for !p.check(.rbrace) && !p.check(.eof) {
		mut method_name := p.consume(.name, 'class method name')!.lit
		mut is_static := false
		if method_name == 'static' && p.check(.name) {
			is_static = true
			method_name = p.advance().lit
		}
		if !p.check(.lparen) {
			value := if p.match_kind(.assign) { p.parse_expr()! } else { Expr{} }
			p.match_kind(.semicolon)
			fields << ClassField{
				name:      method_name
				is_static: is_static
				value:     value
			}
			continue
		}
		params := p.parse_params()!
		body := p.parse_block()!
		if method_name == 'constructor' && !is_static {
			constructor_params = params
			constructor_body = with_param_prologue(body, params)
		} else {
			methods << ClassMethod{
				name:     method_name
				is_static: is_static
				params:   params.names
				defaults: params.defaults
				rest:     params.rest
				body:     with_param_prologue(body, params)
			}
		}
	}
	p.consume(.rbrace, '}')!
	return Stmt{
		kind:     .class_decl
		name:     name
		target:   parent
		params:   constructor_params.names
		defaults: constructor_params.defaults
		rest:     constructor_params.rest
		body:     constructor_body
		methods:  methods
		fields:   fields
	}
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
	mut catch_body := []Stmt{}
	mut finally_body := []Stmt{}
	if p.match_name('catch') {
		p.consume(.lparen, '(')!
		catch_name = p.consume(.name, 'catch binding')!.lit
		p.consume(.rparen, ')')!
		catch_body = p.parse_block()!
	}
	if p.match_name('finally') {
		finally_body = p.parse_block()!
	}
	if catch_body.len == 0 && finally_body.len == 0 {
		return error('expected catch or finally after try at ${p.peek().pos}')
	}
	return Stmt{
		kind:      .try_stmt
		name:      catch_name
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
