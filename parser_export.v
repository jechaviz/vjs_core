module veloscript_core

fn (mut p Parser) parse_export_stmt() !Stmt {
	if p.match_name('default') {
		if p.match_name('function') {
			return p.parse_export_function_stmt()
		}
		if p.match_name('class') {
			return p.parse_class_stmt()
		}
		return Stmt{
			kind:  .expr
			value: p.parse_expr()!
		}
	}
	if p.check_name('const') || p.check_name('let') || p.check_name('var') {
		mode := p.advance().lit
		return p.parse_var_decl_after_keyword(mode)
	}
	if p.match_name('function') {
		return p.parse_export_function_stmt()
	}
	if p.match_name('class') {
		return p.parse_class_stmt()
	}
	if p.match_kind(.lbrace) {
		p.parse_export_specifier_list()!
		return Stmt{
			kind: .expr
		}
	}
	return error('unsupported export statement at ${p.peek().pos}')
}

fn (mut p Parser) parse_export_function_stmt() !Stmt {
	mode := if p.match_kind(.star) { 'generator' } else { '' }
	name := p.consume(.name, 'exported function name')!.lit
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

fn (mut p Parser) parse_export_specifier_list() ! {
	for !p.check(.rbrace) && !p.check(.eof) {
		p.consume(.name, 'export specifier')!
		if p.match_name('as') {
			p.consume(.name, 'export alias')!
		}
		if p.check(.rbrace) {
			break
		}
		p.consume(.comma, ',')!
	}
	p.consume(.rbrace, '}')!
}
