module veloscript_core

fn (mut p Parser) parse_primary() !Expr {
	return p.parse_postfix(p.parse_primary_atom()!)
}

fn (mut p Parser) parse_primary_atom() !Expr {
	mut expr := Expr{}
	if p.match_kind(.str) {
		expr = literal('__str__:${p.previous().lit}')
	} else if p.match_kind(.template) {
		expr = Expr{
			kind:  .template
			value: p.previous().lit
		}
	} else if p.match_kind(.regexp) {
		expr = Expr{
			kind:  .regexp
			value: p.previous().lit
		}
	} else if p.match_kind(.number) {
		expr = literal(p.previous().lit)
	} else if p.match_kind(.lbrace) {
		expr = p.parse_object()!
	} else if p.match_kind(.lbracket) {
		expr = p.parse_array()!
	} else if p.match_kind(.hash) {
		expr = literal('__str__:#${p.consume(.name, 'private name')!.lit}')
	} else if p.check_name('async') && p.check_next_name('function') {
		start := p.peek().pos
		p.advance()
		p.advance()
		mode := if p.match_kind(.star) { '__async_generator__' } else { '__async_function__' }
		mut name := ''
		if p.check(.name) && p.check_next_kind(.lparen) {
			name = p.advance().lit
		}
		params := p.parse_params()!
		body := p.parse_function_block_with_yield(mode == '__async_generator__')!
		expr = Expr{
			kind:     .literal
			value:    mode
			name:     name
			params:   params.names
			defaults: params.defaults
			rest:     params.rest
			body:     with_param_prologue(body, params)
			source:   p.source_from(start)
		}
	} else if p.check_name('function') {
		start := p.peek().pos
		p.advance()
		mode := if p.match_kind(.star) { '__generator__' } else { '__function__' }
		mut name := ''
		if p.check(.name) && p.check_next_kind(.lparen) {
			name = p.advance().lit
		}
		params := p.parse_params()!
		body := p.parse_function_block_with_yield(mode == '__generator__')!
		expr = Expr{
			kind:     .literal
			value:    mode
			name:     name
			params:   params.names
			defaults: params.defaults
			rest:     params.rest
			body:     with_param_prologue(body, params)
			source:   p.source_from(start)
		}
	} else if p.check_name('class') {
		start := p.peek().pos
		p.advance()
		expr = p.parse_class_expression_after_class(start)!
	} else if p.match_kind(.name) {
		name := p.previous().lit
		expr = if name in ['true', 'false', 'null'] {
			literal(name)
		} else {
			identifier(name)
		}
	} else if p.match_kind(.lparen) {
		mut args := [p.parse_expr()!]
		for p.match_kind(.comma) {
			args << p.parse_expr()!
		}
		expr = Expr{
			kind: .group
			args: args
		}
		p.consume(.rparen, ')')!
	} else {
		return error('expected expression at ${p.peek().pos}')
	}
	return expr
}

fn (mut p Parser) parse_class_expression_after_class(start int) !Expr {
	mut name := ''
	if p.check(.name) && !p.check_name('extends') {
		name = p.advance().lit
	}
	parent := if p.match_name('extends') {
		p.parse_class_extends_expr()!
	} else {
		Expr{}
	}
	parsed := p.parse_class_body()!
	return Expr{
		kind:     .class_expr
		value:    name
		name:     if parsed.has_constructor { 'constructor' } else { '' }
		args:     [parent]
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

fn (mut p Parser) parse_postfix(base Expr) !Expr {
	mut expr := base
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
		if p.match_kind(.question_dot) {
			if p.match_kind(.lbracket) {
				key := p.parse_expr()!
				p.consume(.rbracket, ']')!
				expr = Expr{
					kind: .optional_index
					args: [expr, key]
				}
				continue
			}
			if p.match_kind(.lparen) {
				args := p.parse_args()!
				mut call_args := [expr]
				call_args << args
				expr = Expr{
					kind: .optional_call
					args: call_args
				}
				continue
			}
			name := p.parse_property_name('optional member name')!
			expr = Expr{
				kind:  .optional_member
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
		if p.match_kind(.lparen) {
			args := p.parse_args()!
			mut call_args := [expr]
			call_args << args
			expr = Expr{
				kind: .call
				args: call_args
			}
			continue
		}
		if p.match_kind(.template) {
			expr = Expr{
				kind:  .tagged_template
				value: p.previous().lit
				args:  [expr]
			}
			continue
		}
		if p.match_kind(.plus_plus) {
			return Expr{
				kind:  .unary
				value: 'post++'
				args:  [expr]
			}
		}
		if p.match_kind(.minus_minus) {
			return Expr{
				kind:  .unary
				value: 'post--'
				args:  [expr]
			}
		}
		break
	}
	return expr
}

fn (mut p Parser) parse_property_name(expected string) !string {
	if p.match_kind(.hash) {
		return '#${p.consume(.name, expected)!.lit}'
	}
	return p.consume(.name, expected)!.lit
}

fn (mut p Parser) parse_params() !ParamList {
	p.consume(.lparen, '(')!
	return p.parse_params_after_open()
}

fn (mut p Parser) parse_params_after_open() !ParamList {
	mut params := []string{}
	mut defaults := []Expr{}
	mut rest := ''
	mut prologue := []Stmt{}
	if p.match_kind(.rparen) {
		return ParamList{}
	}
	for {
		if p.match_kind(.ellipsis) {
			rest = p.consume(.name, 'rest parameter')!.lit
			p.consume(.rparen, ')')!
			break
		}
		if p.check(.lbrace) || p.check(.lbracket) {
			pattern := p.parse_binding_pattern()!
			name := '__veloscript_param_${params.len}'
			params << name
			defaults << if p.match_kind(.assign) { p.parse_expr()! } else { Expr{} }
			prologue << Stmt{
				kind:   .destructuring_decl
				target: pattern
				value:  identifier(name)
			}
		} else {
			params << p.consume(.name, 'parameter name')!.lit
			defaults << if p.match_kind(.assign) { p.parse_expr()! } else { Expr{} }
		}
		if p.match_kind(.rparen) {
			break
		}
		p.consume(.comma, ',')!
		if p.match_kind(.rparen) {
			break
		}
	}
	return ParamList{
		names:    params
		defaults: defaults
		rest:     rest
		prologue: prologue
	}
}

fn with_param_prologue(body []Stmt, params ParamList) []Stmt {
	if params.prologue.len == 0 {
		return body
	}
	mut merged := params.prologue.clone()
	merged << body
	return merged
}

fn (mut p Parser) parse_args() ![]Expr {
	mut args := []Expr{}
	if p.match_kind(.rparen) {
		return args
	}
	for {
		args << p.parse_spread_or_expr()!
		if p.match_kind(.rparen) {
			break
		}
		p.consume(.comma, ',')!
		if p.match_kind(.rparen) {
			break
		}
	}
	return args
}

fn (mut p Parser) parse_object() !Expr {
	mut keys := []string{}
	mut key_exprs := []Expr{}
	mut values := []Expr{}
	if p.match_kind(.rbrace) {
		return Expr{
			kind: .object
		}
	}
	for {
		if p.match_kind(.ellipsis) {
			keys << '__spread__'
			key_exprs << Expr{}
			values << p.parse_expr()!
		} else if p.match_kind(.star) {
			p.parse_object_generator_method(mut keys, mut key_exprs, mut values, p.previous().pos)!
		} else {
			if p.match_kind(.lbracket) {
				start := p.previous().pos
				key_expr := p.parse_expr()!
				p.consume(.rbracket, ']')!
				keys << '__computed__'
				key_exprs << key_expr
				if p.check(.lparen) {
					params := p.parse_params()!
					values << p.object_method_expr(params, start)!
				} else {
					p.consume(.colon, ':')!
					values << p.parse_expr()!
				}
			} else if p.match_kind(.str) {
				start := p.previous().pos
				key := p.previous().lit
				keys << key
				key_exprs << Expr{}
				if p.check(.lparen) {
					params := p.parse_params()!
					values << p.object_method_expr(params, start)!
				} else {
					p.consume(.colon, ':')!
					values << p.parse_expr()!
				}
			} else if p.match_kind(.number) {
				start := p.previous().pos
				key := object_literal_number_key(p.previous().lit)
				keys << key
				key_exprs << Expr{}
				if p.check(.lparen) {
					params := p.parse_params()!
					values << p.object_method_expr(params, start)!
				} else {
					p.consume(.colon, ':')!
					values << p.parse_expr()!
				}
			} else {
				key_token := p.consume(.name, 'object key')!
				key := key_token.lit
				if key == 'async' && p.match_kind(.star) {
					p.parse_object_method_with_value(mut keys, mut key_exprs, mut values,
						'__async_generator__', key_token.pos)!
				} else if key == 'async' && p.check_async_object_method_start() {
					p.parse_object_method_with_value(mut keys, mut key_exprs, mut values,
						'__async_function__', key_token.pos)!
				} else if is_object_computed_accessor_start(key, p.peek()) {
					p.consume(.lbracket, '[')!
					key_expr := p.parse_expr()!
					p.consume(.rbracket, ']')!
					params := p.parse_params()!
					keys << if key == 'get' {
						'__computed_accessor_get__'
					} else {
						'__computed_accessor_set__'
					}
					key_exprs << key_expr
					values << p.object_method_expr(params, key_token.pos)!
				} else if is_object_accessor_start(key, p.peek(), p.peek_next()) {
					accessor_key := p.parse_object_accessor_key()!
					params := p.parse_params()!
					keys << if key == 'get' {
						accessor_get_key(accessor_key)
					} else {
						accessor_set_key(accessor_key)
					}
					key_exprs << Expr{}
					values << p.object_method_expr(params, key_token.pos)!
				} else if p.check(.lparen) {
					params := p.parse_params()!
					keys << key
					key_exprs << Expr{}
					values << p.object_method_expr(params, key_token.pos)!
				} else if p.match_kind(.colon) {
					keys << key
					key_exprs << Expr{}
					values << p.parse_expr()!
				} else if p.match_kind(.assign) {
					keys << key
					key_exprs << Expr{}
					values << Expr{
						kind: .assignment
						args: [identifier(key), p.parse_expr()!]
					}
				} else {
					keys << key
					key_exprs << Expr{}
					values << identifier(key)
				}
			}
		}
		if p.match_kind(.rbrace) {
			break
		}
		p.consume(.comma, ',')!
		if p.match_kind(.rbrace) {
			break
		}
	}
	return Expr{
		kind:      .object
		keys:      keys
		key_exprs: key_exprs
		args:      values
	}
}

fn (mut p Parser) parse_object_generator_method(mut keys []string, mut key_exprs []Expr, mut values []Expr, start int) ! {
	p.parse_object_method_with_value(mut keys, mut key_exprs, mut values, '__generator__', start)!
}

fn (mut p Parser) parse_object_method_with_value(mut keys []string, mut key_exprs []Expr, mut values []Expr, value string, start int) ! {
	if p.match_kind(.lbracket) {
		key_expr := p.parse_expr()!
		p.consume(.rbracket, ']')!
		params := p.parse_params()!
		keys << '__computed__'
		key_exprs << key_expr
		values << p.object_method_expr_with_value(params, value, start)!
		return
	}
	if p.match_kind(.str) {
		key := p.previous().lit
		params := p.parse_params()!
		keys << key
		key_exprs << Expr{}
		values << p.object_method_expr_with_value(params, value, start)!
		return
	}
	if p.match_kind(.number) {
		key := object_literal_number_key(p.previous().lit)
		params := p.parse_params()!
		keys << key
		key_exprs << Expr{}
		values << p.object_method_expr_with_value(params, value, start)!
		return
	}
	key := p.consume(.name, 'object key')!.lit
	params := p.parse_params()!
	keys << key
	key_exprs << Expr{}
	values << p.object_method_expr_with_value(params, value, start)!
}

fn (p Parser) check_async_object_method_start() bool {
	current := p.peek()
	if current.kind == .lbracket {
		return true
	}
	return (current.kind == .name || current.kind == .str || current.kind == .number)
		&& p.peek_next().kind == .lparen
}

fn is_object_computed_accessor_start(key string, current Token) bool {
	return (key == 'get' || key == 'set') && current.kind == .lbracket
}

fn is_object_accessor_start(key string, current Token, next Token) bool {
	return (key == 'get' || key == 'set')
		&& (current.kind == .name || current.kind == .str || current.kind == .number)
		&& next.kind == .lparen
}

fn (mut p Parser) parse_object_accessor_key() !string {
	if p.match_kind(.str) {
		return p.previous().lit
	}
	if p.match_kind(.number) {
		return object_literal_number_key(p.previous().lit)
	}
	return p.consume(.name, 'accessor key')!.lit
}

fn object_literal_number_key(lit string) string {
	if lit.ends_with('n') && lit.len > 1 {
		raw := numeric_literal_without_separators_until(lit, lit.len - 1)
		return bigint_literal_text(raw) or { raw }
	}
	return trim_number(number_literal_value(lit))
}

fn (mut p Parser) object_method_expr(params ParamList, start int) !Expr {
	return p.object_method_expr_with_value(params, '__function__', start)
}

fn (mut p Parser) object_method_expr_with_value(params ParamList, value string, start int) !Expr {
	body := p.parse_function_block_with_yield(value == '__generator__'
		|| value == '__async_generator__')!
	return Expr{
		kind:     .literal
		value:    value
		params:   params.names
		defaults: params.defaults
		rest:     params.rest
		body:     with_param_prologue(body, params)
		source:   p.source_from(start)
	}
}

fn (mut p Parser) parse_array() !Expr {
	mut values := []Expr{}
	if p.match_kind(.rbracket) {
		return Expr{
			kind: .array
		}
	}
	for {
		if p.check(.comma) {
			values << Expr{}
		} else {
			values << p.parse_spread_or_expr()!
		}
		if p.match_kind(.rbracket) {
			break
		}
		p.consume(.comma, ',')!
		if p.match_kind(.rbracket) {
			break
		}
	}
	return Expr{
		kind: .array
		args: values
	}
}

fn (mut p Parser) parse_spread_or_expr() !Expr {
	if p.match_kind(.ellipsis) {
		return Expr{
			kind: .spread
			args: [p.parse_expr()!]
		}
	}
	return p.parse_expr()
}
