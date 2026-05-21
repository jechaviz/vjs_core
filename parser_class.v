module veloscript_core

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
		method_name, is_static := p.parse_class_element_name()!
		if !p.check(.lparen) {
			fields << p.parse_class_field(method_name, is_static)!
			continue
		}
		params := p.parse_params()!
		body := p.parse_block()!
		if method_name == 'constructor' && !is_static {
			constructor_params = params
			constructor_body = with_param_prologue(body, params)
		} else {
			methods << ClassMethod{
				name:      method_name
				is_static: is_static
				params:    params.names
				defaults:  params.defaults
				rest:      params.rest
				body:      with_param_prologue(body, params)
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

fn (mut p Parser) parse_class_element_name() !(string, bool) {
	if p.match_kind(.hash) {
		return '#${p.consume(.name, 'private class element name')!.lit}', false
	}
	mut name := p.consume(.name, 'class element name')!.lit
	mut is_static := false
	if name == 'static' && (p.check(.name) || p.check(.hash)) {
		is_static = true
		name = if p.match_kind(.hash) {
			'#${p.consume(.name, 'private static class element name')!.lit}'
		} else {
			p.advance().lit
		}
	}
	return name, is_static
}

fn (mut p Parser) parse_class_field(name string, is_static bool) !ClassField {
	value := if p.match_kind(.assign) { p.parse_expr()! } else { Expr{} }
	p.match_kind(.semicolon)
	return ClassField{
		name:      name
		is_static: is_static
		value:     value
	}
}
