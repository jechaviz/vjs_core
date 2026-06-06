module veloscript_core

fn (mut p Parser) parse_stmt() !Stmt {
	if p.match_kind(.semicolon) {
		return Stmt{
			kind: .block
		}
	}
	if p.check_name('async') && p.check_next_name('function') {
		start := p.peek().pos
		p.advance()
		p.advance()
		mode := if p.match_kind(.star) { 'async_generator' } else { 'async' }
		name := p.consume(.name, 'async function name')!.lit
		params := p.parse_params()!
		body := p.parse_function_block_with_yield(mode == 'async_generator')!
		return Stmt{
			kind:     .func_decl
			mode:     mode
			name:     name
			params:   params.names
			defaults: params.defaults
			rest:     params.rest
			body:     with_param_prologue(body, params)
			source:   p.source_from(start)
		}
	}
	if p.check_name('function') {
		start := p.peek().pos
		p.advance()
		mode := if p.match_kind(.star) { 'generator' } else { '' }
		name := p.consume(.name, 'function name')!.lit
		params := p.parse_params()!
		body := p.parse_function_block_with_yield(mode == 'generator')!
		return Stmt{
			kind:     .func_decl
			mode:     mode
			name:     name
			params:   params.names
			defaults: params.defaults
			rest:     params.rest
			body:     with_param_prologue(body, params)
			source:   p.source_from(start)
		}
	}
	if p.check_name('class') {
		start := p.peek().pos
		p.advance()
		return p.parse_class_stmt_with_start(start)
	}
	if p.match_name('export') {
		return p.parse_export_stmt()
	}
	if p.check_name('import') && p.is_import_declaration_start() {
		p.advance()
		return p.parse_import_stmt()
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
	if p.check_name('await') && p.check_next_name('using') {
		p.advance()
		p.advance()
		return p.parse_var_decl_after_keyword('await_using')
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
	mut has_finally := false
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
		has_finally = true
		finally_body = p.parse_block()!
	}
	if !has_catch && !has_finally {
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
