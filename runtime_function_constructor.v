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
	body := normalized_function_constructor_body(normalize_dynamic_function_text(to_js_string(values[values.len - 1])))
	source := 'function anonymous(${param_parts.join(',')}) { ${body} }'
	program := parse(source)!
	if program.stmts.len == 0 || program.stmts[0].kind != .func_decl {
		return error('Function constructor parse failed')
	}
	stmt := program.stmts[0]
	return function_value_with_name(function_value_with_closure(stmt.params, stmt.defaults,
		stmt.rest, stmt.body, {}), 'anonymous')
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
	result := function_constructor_value(values) or {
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
