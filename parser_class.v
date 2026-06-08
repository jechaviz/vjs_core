module veloscript_core

struct ParsedClassBody {
	params          []string
	defaults        []Expr
	rest            string
	body            []Stmt
	methods         []ClassMethod
	fields          []ClassField
	post            []Stmt
	has_constructor bool
}

fn (mut p Parser) parse_class_stmt() !Stmt {
	start := p.previous().pos
	return p.parse_class_stmt_with_start(start)
}

fn (mut p Parser) parse_class_stmt_with_start(start int) !Stmt {
	name := p.consume(.name, 'class name')!.lit
	return p.parse_class_stmt_with_name(name, start)
}

fn (mut p Parser) parse_class_stmt_with_default_name(default_name string) !Stmt {
	start := p.previous().pos
	name := if p.check(.name) && !p.check_name('extends') {
		p.advance().lit
	} else {
		default_name
	}
	return p.parse_class_stmt_with_name(name, start)
}

fn (mut p Parser) parse_class_stmt_with_name(name string, start int) !Stmt {
	parent := if p.match_name('extends') {
		p.parse_class_extends_expr()!
	} else {
		Expr{}
	}
	parsed := p.parse_class_body()!
	return Stmt{
		kind:     .class_decl
		name:     name
		mode:     if parsed.has_constructor { 'constructor' } else { '' }
		target:   parent
		params:   parsed.params
		defaults: parsed.defaults
		rest:     parsed.rest
		body:     parsed.body
		methods:  parsed.methods
		fields:   parsed.fields
		post:     parsed.post
		source:   p.source_from(start)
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
	mut has_constructor := false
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
		mut method_start := p.peek().pos
		if p.check_name('static') && p.check_async_class_method_start(1) {
			p.advance()
			method_start = p.peek().pos
			p.advance()
			explicit_static = true
			method_mode = if p.match_kind(.star) {
				'__async_generator__'
			} else {
				'__async_function__'
			}
		} else if p.check_async_class_method_start(0) {
			method_start = p.peek().pos
			p.advance()
			method_mode = if p.match_kind(.star) {
				'__async_generator__'
			} else {
				'__async_function__'
			}
		} else if p.check_name('static') && p.peek_at(1).kind == .star {
			p.advance()
			method_start = p.peek().pos
			p.advance()
			explicit_static = true
			method_mode = '__generator__'
		} else if p.match_kind(.star) {
			method_start = p.previous().pos
			method_mode = '__generator__'
		} else if p.check_name('static') && p.check_class_element_key_start_at(1) {
			method_start = p.peek_at(1).pos
		}
		method_name, is_static, name_expr, accessor := p.parse_class_element_name()!
		final_static := is_static || explicit_static
		if !p.check(.lparen) {
			fields << p.parse_class_field(method_name, final_static, name_expr)!
			continue
		}
		params := p.parse_params()!
		body := p.parse_function_block_with_yield(method_mode == '__generator__'
			|| method_mode == '__async_generator__')!
		source := p.source_from(method_start)
		if method_name == 'constructor' && !final_static {
			constructor_params = params
			constructor_body = with_param_prologue(body, params)
			has_constructor = true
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
				source:    source
			}
		}
	}
	p.consume(.rbrace, '}')!
	return ParsedClassBody{
		params:          constructor_params.names
		defaults:        constructor_params.defaults
		rest:            constructor_params.rest
		body:            constructor_body
		methods:         methods
		fields:          fields
		post:            static_blocks
		has_constructor: has_constructor
	}
}

fn (mut p Parser) parse_class_element_name() !(string, bool, Expr, string) {
	mut name, mut name_expr := p.parse_class_element_key('class element name')!
	mut is_static := false
	if name == 'static' && p.check_class_element_key_start() {
		is_static = true
		name, name_expr = p.parse_class_element_key('static class element name')!
	}
	mut accessor := ''
	if (name == 'get' || name == 'set') && p.check_class_element_key_start() {
		accessor = name
		name, name_expr = p.parse_class_element_key('class accessor name')!
	}
	return name, is_static, name_expr, accessor
}

fn (p Parser) check_class_element_key_start() bool {
	return p.check(.name) || p.check(.hash) || p.check(.lbracket) || p.check(.str)
		|| p.check(.number)
}

fn (p Parser) check_class_element_key_start_at(offset int) bool {
	kind := p.peek_at(offset).kind
	return kind == .name || kind == .hash || kind == .lbracket || kind == .str || kind == .number
}

fn (p Parser) check_async_class_method_start(offset int) bool {
	return p.peek_at(offset).kind == .name && p.peek_at(offset).lit == 'async'
		&& p.peek_at(offset + 1).kind != .lparen
		&& (p.peek_at(offset + 1).kind == .star || p.check_class_element_key_start_at(offset + 1))
}

fn (mut p Parser) parse_class_element_key(expected string) !(string, Expr) {
	if p.match_kind(.hash) {
		return '#${p.consume(.name, expected)!.lit}', Expr{}
	}
	if p.match_kind(.lbracket) {
		name_expr := p.parse_expr()!
		p.consume(.rbracket, ']')!
		return '__computed__', name_expr
	}
	if p.match_kind(.str) {
		return p.previous().lit, Expr{}
	}
	if p.match_kind(.number) {
		return object_literal_number_key(p.previous().lit), Expr{}
	}
	return p.consume(.name, expected)!.lit, Expr{}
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
