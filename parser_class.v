module veloscript_core

struct ParsedClassBody {
	params   []string
	defaults []Expr
	rest     string
	body     []Stmt
	methods  []ClassMethod
	fields   []ClassField
	post     []Stmt
}

fn (mut p Parser) parse_class_stmt() !Stmt {
	name := p.consume(.name, 'class name')!.lit
	return p.parse_class_stmt_with_name(name)
}

fn (mut p Parser) parse_class_stmt_with_default_name(default_name string) !Stmt {
	name := if p.check(.name) && !p.check_name('extends') {
		p.advance().lit
	} else {
		default_name
	}
	return p.parse_class_stmt_with_name(name)
}

fn (mut p Parser) parse_class_stmt_with_name(name string) !Stmt {
	parent := if p.match_name('extends') {
		p.parse_class_extends_expr()!
	} else {
		Expr{}
	}
	parsed := p.parse_class_body()!
	return Stmt{
		kind:     .class_decl
		name:     name
		target:   parent
		params:   parsed.params
		defaults: parsed.defaults
		rest:     parsed.rest
		body:     parsed.body
		methods:  parsed.methods
		fields:   parsed.fields
		post:     parsed.post
	}
}

fn (mut p Parser) parse_class_extends_expr() !Expr {
	if p.check(.lbrace) {
		return error('parent class name')
	}
	return p.parse_primary()
}

fn (mut p Parser) parse_class_body() !ParsedClassBody {
	p.consume(.lbrace, '{')!
	mut constructor_params := ParamList{}
	mut constructor_body := []Stmt{}
	mut methods := []ClassMethod{}
	mut fields := []ClassField{}
	mut static_blocks := []Stmt{}
	for !p.check(.rbrace) && !p.check(.eof) {
		if p.check_name('static') && p.peek_at(1).kind == .lbrace {
			p.advance()
			p.consume(.lbrace, '{')!
			for stmt in p.parse_block_after_open()! {
				static_blocks << stmt
			}
			continue
		}
		mut method_mode := ''
		mut explicit_static := false
		if p.check_name('static') && p.peek_at(1).kind == .star {
			p.advance()
			p.advance()
			explicit_static = true
			method_mode = '__generator__'
		} else if p.match_kind(.star) {
			method_mode = '__generator__'
		}
		method_name, is_static, name_expr, accessor := p.parse_class_element_name()!
		final_static := is_static || explicit_static
		if !p.check(.lparen) {
			fields << p.parse_class_field(method_name, final_static, name_expr)!
			continue
		}
		params := p.parse_params()!
		body := p.parse_block()!
		if method_name == 'constructor' && !final_static {
			constructor_params = params
			constructor_body = with_param_prologue(body, params)
		} else {
			methods << ClassMethod{
				name:      method_name
				name_expr: name_expr
				is_static: final_static
				mode:      method_mode
				accessor:  accessor
				params:    params.names
				defaults:  params.defaults
				rest:      params.rest
				body:      with_param_prologue(body, params)
			}
		}
	}
	p.consume(.rbrace, '}')!
	return ParsedClassBody{
		params:   constructor_params.names
		defaults: constructor_params.defaults
		rest:     constructor_params.rest
		body:     constructor_body
		methods:  methods
		fields:   fields
		post:     static_blocks
	}
}

fn (mut p Parser) parse_class_element_name() !(string, bool, Expr, string) {
	if p.match_kind(.hash) {
		return '#${p.consume(.name, 'private class element name')!.lit}', false, Expr{}, ''
	}
	if p.match_kind(.lbracket) {
		name_expr := p.parse_expr()!
		p.consume(.rbracket, ']')!
		return '__computed__', false, name_expr, ''
	}
	mut name := p.consume(.name, 'class element name')!.lit
	mut is_static := false
	mut name_expr := Expr{}
	if name == 'static' && (p.check(.name) || p.check(.hash) || p.check(.lbracket)) {
		is_static = true
		if p.match_kind(.lbracket) {
			name_expr = p.parse_expr()!
			p.consume(.rbracket, ']')!
			name = '__computed__'
		} else if p.match_kind(.hash) {
			name = '#${p.consume(.name, 'private static class element name')!.lit}'
		} else {
			name = p.advance().lit
		}
	}
	mut accessor := ''
	if (name == 'get' || name == 'set') && (p.check(.name) || p.check(.hash) || p.check(.lbracket)) {
		accessor = name
		if p.match_kind(.lbracket) {
			name_expr = p.parse_expr()!
			p.consume(.rbracket, ']')!
			name = '__computed__'
		} else if p.match_kind(.hash) {
			name = '#${p.consume(.name, 'private class accessor name')!.lit}'
		} else {
			name = p.advance().lit
		}
	}
	return name, is_static, name_expr, accessor
}

fn (mut p Parser) parse_class_field(name string, is_static bool, name_expr Expr) !ClassField {
	value := if p.match_kind(.assign) { p.parse_expr()! } else { Expr{} }
	p.match_kind(.semicolon)
	return ClassField{
		name:      name
		name_expr: name_expr
		is_static: is_static
		value:     value
	}
}
