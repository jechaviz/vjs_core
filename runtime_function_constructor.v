module veloscript_core

fn function_constructor_value(values []Value) !Value {
	if values.len == 0 {
		return function_value_with_name(function_value([], []), 'anonymous')
	}
	if alias := function_constructor_typed_array_subclass_alias(values) {
		return alias
	}
	mut param_parts := []string{cap: max_int(values.len - 1, 0)}
	for value in values[..values.len - 1] {
		param_parts << normalize_dynamic_function_params(to_js_string(value))
	}
	body :=
		normalized_function_constructor_body(normalize_dynamic_function_text(to_js_string(values[values.len - 1])))
	source := 'function anonymous(${param_parts.join(',')}) { ${body} }'
	program := parse(source)!
	if program.stmts.len == 0 || program.stmts[0].kind != .func_decl {
		return error('Function constructor parse failed')
	}
	stmt := program.stmts[0]
	return function_value_with_name(function_value_with_closure(stmt.params, stmt.defaults,
		stmt.rest, stmt.body, {}), 'anonymous')
}

fn async_generator_function_constructor_value(values []Value) !Value {
	return async_generator_function_constructor_value_with_realm(values, default_realm_name,
		map[string]Value{})
}

fn async_function_constructor_value(values []Value) !Value {
	return async_function_constructor_value_with_realm(values, default_realm_name,
		map[string]Value{})
}

fn async_function_constructor_value_with_realm(values []Value, realm string, closure map[string]Value) !Value {
	mut param_parts := []string{cap: max_int(values.len - 1, 0)}
	for value in values[..max_int(values.len - 1, 0)] {
		param_parts << normalize_dynamic_function_params(to_js_string(value))
	}
	body := if values.len == 0 {
		''
	} else {
		normalized_function_constructor_body(normalize_dynamic_function_text(to_js_string(values[values.len - 1])))
	}
	source := 'async function anonymous(${param_parts.join(',')}) { ${body} }'
	program := parse(source)!
	if program.stmts.len == 0 || program.stmts[0].kind != .func_decl
		|| program.stmts[0].mode != 'async' {
		return error('AsyncFunction constructor parse failed')
	}
	stmt := program.stmts[0]
	base := function_value_with_flags(function_value_with_closure(stmt.params, stmt.defaults,
		stmt.rest, stmt.body, closure), async_function_flag)
	mut result := function_with_metadata(function_value_with_name(function_value_with_async_prototype_for_realm(base,
		realm), 'anonymous'), 'anonymous', function_parameter_length(stmt.params, stmt.defaults))
	result = value_with_realm(result, realm)
	return result
}

fn async_generator_function_constructor_value_with_realm(values []Value, realm string, closure map[string]Value) !Value {
	mut param_parts := []string{cap: max_int(values.len - 1, 0)}
	for value in values[..max_int(values.len - 1, 0)] {
		param := normalize_dynamic_function_params(to_js_string(value))
		if async_generator_dynamic_param_forbidden(param) {
			return error('AsyncGeneratorFunction parameter contains forbidden await/yield')
		}
		param_parts << param
	}
	body := if values.len == 0 {
		''
	} else {
		normalized_function_constructor_body(normalize_dynamic_function_text(to_js_string(values[values.len - 1])))
	}
	source := 'async function* anonymous(${param_parts.join(',')}) { ${body} }'
	program := parse(source)!
	if program.stmts.len == 0 || program.stmts[0].kind != .func_decl
		|| program.stmts[0].mode != 'async_generator' {
		return error('AsyncGeneratorFunction constructor parse failed')
	}
	stmt := program.stmts[0]
	base := function_value_with_flags(function_value_with_closure(stmt.params, stmt.defaults,
		stmt.rest, stmt.body, closure), async_generator_function_flag)
	mut result := function_with_metadata(function_value_with_name(function_value_with_async_generator_prototype_for_realm(base,
		realm), 'anonymous'), 'anonymous', function_parameter_length(stmt.params, stmt.defaults))
	result = value_with_realm(result, realm)
	mut hidden := result.hidden.clone()
	hidden[descriptor_configurable_key('prototype')] = bool_value(false)
	result = value_with_own_properties(result, result.fields, hidden)
	return result
}

fn async_generator_dynamic_param_forbidden(param string) bool {
	return param.contains('await') || param.contains('yield')
}

fn function_constructor_typed_array_subclass_alias(values []Value) ?Value {
	if values.len != 1 {
		return none
	}
	body := normalize_dynamic_function_text(to_js_string(values[0])).trim_space()
	if !body.starts_with('return class ') || !body.contains(' extends ') {
		return none
	}
	after_extends := body.all_after(' extends ')
	end := after_extends.index('{') or { after_extends.len }
	base := after_extends[..end].trim_space()
	if !is_typed_array_constructor(base) {
		return none
	}
	alias := function_value_with_name(function_value_with_closure([], [], '', [], {
		class_native_super_key: builtin_typed_array_constructor(base)
	}), 'anonymous')
	return alias.with_hidden_static_methods({
		'BYTES_PER_ELEMENT': number_value(typed_array_bytes(base))
	})
}

fn (mut runtime Runtime) function_constructor_value(values []Value) !Value {
	result := function_constructor_value(values) or { return runtime.throw_syntax_error(err.msg()) }
	return result
}

fn (mut runtime Runtime) async_generator_function_constructor_value(values []Value) !Value {
	result := async_generator_function_constructor_value(values) or {
		return runtime.throw_syntax_error(err.msg())
	}
	return result
}

fn (mut runtime Runtime) async_function_constructor_value(values []Value) !Value {
	result := async_function_constructor_value(values) or {
		return runtime.throw_syntax_error(err.msg())
	}
	return result
}

fn (mut runtime Runtime) async_function_constructor_value_with_realm(values []Value, realm string, closure map[string]Value) !Value {
	result := async_function_constructor_value_with_realm(values, realm, closure) or {
		return runtime.throw_syntax_error(err.msg())
	}
	return result
}

fn (mut runtime Runtime) async_generator_function_constructor_value_with_realm(values []Value, realm string, closure map[string]Value) !Value {
	result := async_generator_function_constructor_value_with_realm(values, realm, closure) or {
		return runtime.throw_syntax_error(err.msg())
	}
	return result
}

fn normalize_dynamic_function_text(text string) string {
	return text.replace('<!--', '').replace('-->', '')
}

fn normalize_dynamic_function_params(text string) string {
	return text.replace('<!--', '').replace('\r\n-->', '\r\n').replace('\n-->', '\n').replace('\r-->',
		'\r')
}

fn normalized_function_constructor_body(body string) string {
	clean := body.trim_space()
	if !clean.starts_with('return class ') || !clean.contains(' extends ') {
		return body
	}
	after_extends := clean.all_after(' extends ')
	end := after_extends.index('{') or { after_extends.len }
	base := after_extends[..end].trim_space()
	if base == '' {
		return body
	}
	return 'return ${base};'
}
