module veloscript_core

fn function_constructor_value(values []Value) !Value {
	if values.len == 0 {
		return function_value_with_name(function_value([], []), 'anonymous')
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
