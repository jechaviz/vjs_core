module veloscript_core

import strings

const function_source_storage_key = '__veloscript_function_source__'

fn function_constructor_value(values []Value) !Value {
	return function_constructor_from_texts(dynamic_function_texts(values))!
}

fn function_constructor_from_texts(texts []string) !Value {
	return function_constructor_from_texts_with_closure(texts, map[string]Value{})!
}

fn function_constructor_from_texts_with_closure(texts []string, closure map[string]Value) !Value {
	return function_constructor_from_texts_with_closure_for_realm(texts, closure,
		default_realm_name)!
}

fn function_constructor_from_texts_with_closure_for_realm(texts []string, closure map[string]Value, realm string) !Value {
	if texts.len == 0 {
		source := dynamic_function_source_text('function', '', '')
		result := function_value_with_internal_prototype_for_realm(function_value_with_name(function_value_with_closure([],
			[], '', [], closure), 'anonymous'), realm)
		return function_with_dynamic_source_text(result, source)
	}
	if texts.len == 1 {
		if alias := function_constructor_typed_array_subclass_alias_body(texts[0]) {
			return function_value_with_internal_prototype_for_realm(alias, realm)
		}
	}
	params := dynamic_function_params_source(texts[..texts.len - 1], false)!
	body :=
		normalized_function_constructor_body(normalize_dynamic_function_text(texts[texts.len - 1]))
	source := dynamic_function_source_text('function', params, body)
	program := parse(source)!
	if program.stmts.len == 0 || program.stmts[0].kind != .func_decl {
		return error('Function constructor parse failed')
	}
	stmt := program.stmts[0]
	validate_dynamic_function_params(stmt)!
	validate_dynamic_function_strict_params(stmt)!
	validate_dynamic_function_private_identifiers(stmt)!
	result := function_value_with_internal_prototype_for_realm(function_value_with_name(function_value_with_closure(stmt.params,
		stmt.defaults, stmt.rest, stmt.body, closure), 'anonymous'), realm)
	return function_with_dynamic_source_text(result, source)
}

fn dynamic_function_texts(values []Value) []string {
	mut texts := []string{cap: values.len}
	for value in values {
		texts << to_js_string(value)
	}
	return texts
}

fn dynamic_function_params_source(texts []string, forbid_async_generator bool) !string {
	mut out := strings.new_builder(texts.len * 4)
	for index, text in texts {
		param := normalize_dynamic_function_params(text)
		if forbid_async_generator && async_generator_dynamic_param_forbidden(param) {
			return error('AsyncGeneratorFunction parameter contains forbidden await/yield')
		}
		if index > 0 {
			out.write_u8(`,`)
		}
		out.write_string(param)
	}
	return out.str()
}

fn dynamic_function_source_text(prefix string, params string, body string) string {
	return '${prefix} anonymous(${params}\n) {\n${body}\n}'
}

fn function_with_source_text(value Value, source string) Value {
	mut hidden := value.hidden.clone()
	hidden[function_source_storage_key] = string_value(source)
	return value_with_own_properties(value, value.fields, hidden)
}

fn function_with_dynamic_source_text(value Value, source string) Value {
	return Value{
		...function_with_source_text(value, source)
		dynamic_function: true
	}
}

fn function_constructor_typed_array_subclass_alias_body(body_text string) ?Value {
	body := normalize_dynamic_function_text(body_text).trim_space()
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

fn (mut runtime Runtime) dynamic_function_texts(values []Value) ![]string {
	mut texts := []string{cap: values.len}
	for value in values {
		text := runtime.to_js_string_value(value)!
		if runtime.throwing {
			return []string{}
		}
		texts << text
	}
	return texts
}

fn (mut runtime Runtime) function_constructor_value(values []Value) !Value {
	texts := runtime.dynamic_function_texts(values)!
	if runtime.throwing {
		return undefined_value()
	}
	result := function_constructor_from_texts(texts) or {
		return runtime.throw_syntax_error(err.msg())
	}
	return result
}

fn async_generator_function_constructor_value(values []Value) !Value {
	return async_generator_function_constructor_value_with_realm(values, default_realm_name,
		map[string]Value{})
}

fn generator_function_constructor_value(values []Value) !Value {
	return generator_function_constructor_value_with_realm(values, default_realm_name,
		map[string]Value{})
}

fn generator_function_constructor_value_with_realm(values []Value, realm string, closure map[string]Value) !Value {
	return generator_function_constructor_from_texts_with_realm(dynamic_function_texts(values),
		realm, closure)!
}

fn async_function_constructor_value(values []Value) !Value {
	return async_function_constructor_value_with_realm(values, default_realm_name,
		map[string]Value{})
}

fn async_function_constructor_value_with_realm(values []Value, realm string, closure map[string]Value) !Value {
	return async_function_constructor_from_texts_with_realm(dynamic_function_texts(values), realm,
		closure)!
}

fn async_function_constructor_from_texts_with_realm(texts []string, realm string, closure map[string]Value) !Value {
	params := if texts.len > 0 {
		dynamic_function_params_source(texts[..texts.len - 1], false)!
	} else {
		''
	}
	body := if texts.len == 0 {
		''
	} else {
		normalized_function_constructor_body(normalize_dynamic_function_text(texts[texts.len - 1]))
	}
	source := dynamic_function_source_text('async function', params, body)
	program := parse(source)!
	if program.stmts.len == 0 || program.stmts[0].kind != .func_decl
		|| program.stmts[0].mode != 'async' {
		return error('AsyncFunction constructor parse failed')
	}
	stmt := program.stmts[0]
	validate_dynamic_function_params(stmt)!
	validate_dynamic_function_strict_params(stmt)!
	validate_dynamic_function_private_identifiers(stmt)!
	base := function_value_with_flags(function_value_with_closure(stmt.params, stmt.defaults,
		stmt.rest, stmt.body, closure), async_function_flag)
	mut result := function_with_metadata(function_value_with_name(function_value_with_async_prototype_for_realm(base,
		realm), 'anonymous'), 'anonymous', function_parameter_length(stmt.params, stmt.defaults))
	result = value_with_realm(result, realm)
	return function_with_dynamic_source_text(result, source)
}

fn async_generator_function_constructor_value_with_realm(values []Value, realm string, closure map[string]Value) !Value {
	return async_generator_function_constructor_from_texts_with_realm(dynamic_function_texts(values),
		realm, closure)!
}

fn async_generator_function_constructor_from_texts_with_realm(texts []string, realm string, closure map[string]Value) !Value {
	params := if texts.len > 0 {
		dynamic_function_params_source(texts[..texts.len - 1], true)!
	} else {
		''
	}
	body := if texts.len == 0 {
		''
	} else {
		normalized_function_constructor_body(normalize_dynamic_function_text(texts[texts.len - 1]))
	}
	source := dynamic_function_source_text('async function*', params, body)
	program := parse(source)!
	if program.stmts.len == 0 || program.stmts[0].kind != .func_decl
		|| program.stmts[0].mode != 'async_generator' {
		return error('AsyncGeneratorFunction constructor parse failed')
	}
	stmt := program.stmts[0]
	validate_dynamic_function_params(stmt)!
	validate_dynamic_function_strict_params(stmt)!
	validate_dynamic_function_private_identifiers(stmt)!
	base := function_value_with_flags(function_value_with_closure(stmt.params, stmt.defaults,
		stmt.rest, stmt.body, closure), async_generator_function_flag)
	mut result := function_with_metadata(function_value_with_name(function_value_with_async_generator_prototype_for_realm(base,
		realm), 'anonymous'), 'anonymous', function_parameter_length(stmt.params, stmt.defaults))
	result = value_with_realm(result, realm)
	mut hidden := result.hidden.clone()
	hidden[descriptor_configurable_key('prototype')] = bool_value(false)
	result = value_with_own_properties(result, result.fields, hidden)
	return function_with_dynamic_source_text(result, source)
}

fn generator_function_constructor_from_texts_with_realm(texts []string, realm string, closure map[string]Value) !Value {
	params := if texts.len > 0 {
		dynamic_generator_function_params_source(texts[..texts.len - 1])!
	} else {
		''
	}
	body := if texts.len == 0 {
		''
	} else {
		normalized_function_constructor_body(normalize_dynamic_function_text(texts[texts.len - 1]))
	}
	source := dynamic_function_source_text('function*', params, body)
	program := parse(source)!
	if program.stmts.len == 0 || program.stmts[0].kind != .func_decl
		|| program.stmts[0].mode != 'generator' {
		return error('GeneratorFunction constructor parse failed')
	}
	stmt := program.stmts[0]
	validate_dynamic_function_params(stmt)!
	validate_dynamic_function_strict_params(stmt)!
	validate_dynamic_function_private_identifiers(stmt)!
	base := function_value_with_flags(function_value_with_closure(stmt.params, stmt.defaults,
		stmt.rest, stmt.body, closure), generator_function_flag)
	mut result := function_with_metadata(function_value_with_name(function_value_with_generator_prototype_for_realm(base,
		realm), 'anonymous'), 'anonymous', function_parameter_length(stmt.params, stmt.defaults))
	result = value_with_realm(result, realm)
	mut hidden := result.hidden.clone()
	hidden[descriptor_configurable_key('prototype')] = bool_value(false)
	result = value_with_own_properties(result, result.fields, hidden)
	return function_with_dynamic_source_text(result, source)
}

fn async_generator_dynamic_param_forbidden(param string) bool {
	return param.contains('await') || param.contains('yield')
}

fn dynamic_generator_function_params_source(texts []string) !string {
	params := dynamic_function_params_source(texts, false)!
	if params.contains('yield') {
		return error('GeneratorFunction parameter contains forbidden yield')
	}
	return params
}

fn validate_dynamic_function_params(stmt Stmt) ! {
	for param in stmt.params {
		validate_dynamic_function_parameter_name(param)!
	}
	if stmt.rest != '' {
		validate_dynamic_function_parameter_name(stmt.rest)!
	}
}

fn validate_dynamic_function_parameter_name(name string) ! {
	if dynamic_function_reserved_parameter_name(name) {
		return error('reserved parameter name ${name}')
	}
}

fn dynamic_function_reserved_parameter_name(name string) bool {
	return name in ['break', 'case', 'catch', 'class', 'const', 'continue', 'debugger', 'default',
		'delete', 'do', 'else', 'export', 'extends', 'false', 'finally', 'for', 'function', 'if',
		'import', 'in', 'instanceof', 'new', 'null', 'return', 'super', 'switch', 'this', 'throw',
		'true', 'try', 'typeof', 'var', 'void', 'while', 'with']
}

fn validate_dynamic_function_strict_params(stmt Stmt) ! {
	if !has_strict_directive(stmt.body) {
		return
	}
	if stmt.source.contains('with (') || stmt.source.contains('with(') {
		return error('with statement not allowed in strict mode function')
	}
	mut seen := map[string]bool{}
	for param in stmt.params {
		if strict_dynamic_function_forbidden_parameter_name(param) {
			return error('forbidden parameter name in strict mode function')
		}
		if seen[param] {
			return error('duplicate parameter name in strict mode function')
		}
		seen[param] = true
	}
	if stmt.rest != '' {
		if strict_dynamic_function_forbidden_parameter_name(stmt.rest) {
			return error('forbidden parameter name in strict mode function')
		}
		if seen[stmt.rest] {
			return error('duplicate parameter name in strict mode function')
		}
	}
}

fn strict_dynamic_function_forbidden_parameter_name(name string) bool {
	return name == 'eval' || name == 'arguments'
}

fn (mut runtime Runtime) async_generator_function_constructor_value(values []Value) !Value {
	texts := runtime.dynamic_function_texts(values)!
	if runtime.throwing {
		return undefined_value()
	}
	result := async_generator_function_constructor_from_texts_with_realm(texts, default_realm_name,
		map[string]Value{}) or { return runtime.throw_syntax_error(err.msg()) }
	return result
}

fn (mut runtime Runtime) generator_function_constructor_value(values []Value) !Value {
	texts := runtime.dynamic_function_texts(values)!
	if runtime.throwing {
		return undefined_value()
	}
	result := generator_function_constructor_from_texts_with_realm(texts, default_realm_name,
		map[string]Value{}) or { return runtime.throw_syntax_error(err.msg()) }
	return result
}

fn (mut runtime Runtime) generator_function_constructor_value_with_realm(values []Value, realm string, closure map[string]Value) !Value {
	texts := runtime.dynamic_function_texts(values)!
	if runtime.throwing {
		return undefined_value()
	}
	result := generator_function_constructor_from_texts_with_realm(texts, realm, closure) or {
		return runtime.throw_syntax_error(err.msg())
	}
	return result
}

fn (mut runtime Runtime) async_function_constructor_value(values []Value) !Value {
	texts := runtime.dynamic_function_texts(values)!
	if runtime.throwing {
		return undefined_value()
	}
	result := async_function_constructor_from_texts_with_realm(texts, default_realm_name,
		map[string]Value{}) or { return runtime.throw_syntax_error(err.msg()) }
	return result
}

fn (mut runtime Runtime) async_function_constructor_value_with_realm(values []Value, realm string, closure map[string]Value) !Value {
	texts := runtime.dynamic_function_texts(values)!
	if runtime.throwing {
		return undefined_value()
	}
	result := async_function_constructor_from_texts_with_realm(texts, realm, closure) or {
		return runtime.throw_syntax_error(err.msg())
	}
	return result
}

fn (mut runtime Runtime) async_generator_function_constructor_value_with_realm(values []Value, realm string, closure map[string]Value) !Value {
	texts := runtime.dynamic_function_texts(values)!
	if runtime.throwing {
		return undefined_value()
	}
	result := async_generator_function_constructor_from_texts_with_realm(texts, realm, closure) or {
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
