module vjs_core

fn is_global_builtin(name string) bool {
	if is_runtime_coercive_global_builtin(name) {
		return true
	}
	return match name {
		'Function', 'Object', 'Array', 'Symbol', 'Boolean', 'Date', 'RegExp', 'Iterator', 'Proxy',
		'setTimeout', 'setInterval', 'fetch', 'import', 'eval' {
			true
		}
		else {
			false
		}
	}
}

fn (mut runtime Runtime) call_global_builtin(name string, args []Expr) !Value {
	if name == 'eval' {
		return runtime.eval_builtin(args)
	}
	if name == 'Symbol' {
		return runtime.symbol_constructor_values(runtime.eval_argument_values(args)!)
	}
	if name == 'Function' {
		return runtime.function_constructor_value(runtime.eval_argument_values(args)!)
	}
	if name == 'Date' {
		runtime.eval_argument_values(args)!
		if runtime.throwing {
			return undefined_value()
		}
		return runtime.date_function_call_value()
	}
	if name == 'Array' {
		return runtime.array_constructor_values(runtime.eval_argument_values(args)!)
	}
	if name == 'Iterator' {
		return runtime.throw_type_error('Iterator constructor requires a distinct newTarget')
	}
	if name == 'Object' {
		values := runtime.eval_argument_values(args)!
		value := if values.len > 0 { values[0] } else { undefined_value() }
		return runtime.object_constructor_value(value)
	}
	if name == 'RegExp' {
		return runtime.regexp_call_runtime_values(runtime.eval_argument_values(args)!)
	}
	if name == 'Proxy' {
		return runtime.throw_type_error('Proxy constructor requires new')
	}
	if name == 'import' {
		return runtime.dynamic_import_promise(runtime.eval_argument_values(args)!)
	}
	if name == 'setTimeout' || name == 'setInterval' {
		return runtime.call_global_set_timeout_values(runtime.eval_argument_values(args)!)
	}
	if name == 'fetch' {
		return runtime.call_host_fetch_values(runtime.eval_argument_values(args)!)
	}
	if is_runtime_coercive_global_builtin(name) {
		return runtime.call_runtime_coercive_global_builtin_values(name,
			runtime.eval_argument_values(args)!)
	}
	return call_global_builtin_values(name, runtime.eval_argument_values(args)!)
}

fn (mut runtime Runtime) dynamic_import_promise(values []Value) !Value {
	specifier := if values.len > 0 { values[0] } else { undefined_value() }
	if source := module_source_specifier(specifier) {
		namespace := runtime.module_namespace(source) or {
			return runtime.settled_promise(string_value(err.msg()), true)
		}
		return runtime.settled_promise(namespace, false)
	}
	source := runtime.to_js_string_value(specifier)!
	if runtime.throwing {
		thrown := runtime.throw_value
		runtime.throwing = false
		runtime.throw_value = undefined_value()
		return runtime.settled_promise(thrown, true)
	}
	namespace := runtime.module_namespace(source) or {
		return runtime.settled_promise(string_value(err.msg()), true)
	}
	return runtime.settled_promise(namespace, false)
}

fn (mut runtime Runtime) dynamic_import_source_promise(values []Value) !Value {
	specifier := if values.len > 0 { values[0] } else { undefined_value() }
	if _ := module_source_specifier(specifier) {
		return runtime.settled_promise(specifier, false)
	}
	source := runtime.to_js_string_value(specifier)!
	if runtime.throwing {
		thrown := runtime.throw_value
		runtime.throwing = false
		runtime.throw_value = undefined_value()
		return runtime.settled_promise(thrown, true)
	}
	module_source := runtime.module_source_object(source) or {
		return runtime.settled_promise(string_value(err.msg()), true)
	}
	return runtime.settled_promise(module_source, false)
}

fn (mut runtime Runtime) dynamic_import_defer_promise(values []Value) !Value {
	specifier := if values.len > 0 { values[0] } else { undefined_value() }
	source := runtime.to_js_string_value(specifier)!
	if runtime.throwing {
		thrown := runtime.throw_value
		runtime.throwing = false
		runtime.throw_value = undefined_value()
		return runtime.settled_promise(thrown, true)
	}
	runtime.module_source_object(source) or {
		return runtime.settled_promise(string_value(err.msg()), true)
	}
	return runtime.settled_promise(runtime.deferred_module_namespace_object(source), false)
}

fn call_global_builtin_values(name string, values []Value) !Value {
	value := if values.len > 0 { values[0] } else { undefined_value() }
	return match name {
		'Object' {
			object_constructor_value(value)
		}
		'Function' {
			function_constructor_value(values)!
		}
		'Array' {
			array_constructor_values(values)
		}
		'Number' {
			number_value(to_number(value))
		}
		'BigInt' {
			bigint_constructor_value(value)!
		}
		'String' {
			string_value(to_js_string(value))
		}
		'Symbol' {
			symbol_value('detached:${value.display()}')
		}
		'Boolean' {
			bool_value(value.truthy())
		}
		'Date' {
			detached_date_function_call_value()
		}
		'Error', 'EvalError', 'RangeError', 'ReferenceError', 'SyntaxError', 'TypeError',
		'URIError' {
			error_object_value_from_values(name, values)!
		}
		'AggregateError' {
			error('AggregateError requires runtime construction')
		}
		'SuppressedError' {
			error('SuppressedError requires runtime construction')
		}
		'RegExp' {
			regexp_constructor_values(values)!
		}
		'Proxy' {
			proxy_constructor_values(values)!
		}
		'parseInt' {
			number_value(parse_int_value(value.display(), parse_int_radix_arg(values)))
		}
		'parseFloat' {
			number_value(parse_float_value(value.display()))
		}
		'isNaN' {
			bool_value(is_nan_number(to_number(value)))
		}
		'isFinite' {
			bool_value(is_finite_number(to_number(value)))
		}
		'encodeURI' {
			string_value(encode_uri_string(to_js_string(value), false)!)
		}
		'decodeURI' {
			string_value(decode_uri_string(to_js_string(value), false)!)
		}
		'encodeURIComponent' {
			string_value(encode_uri_string(to_js_string(value), true)!)
		}
		'decodeURIComponent' {
			string_value(decode_uri_string(to_js_string(value), true)!)
		}
		'escape' {
			string_value(escape_string(to_js_string(value)))
		}
		'unescape' {
			string_value(unescape_string(to_js_string(value)))
		}
		'matchMedia' {
			mut mq := ''
			if values.len > 0 {
				mq = value.display()
			}
			media_query_list_value(mq)
		}
		'btoa' {
			string_value(browser_btoa(to_js_string(value)))
		}
		'atob' {
			string_value(browser_atob(to_js_string(value)))
		}
		'requestAnimationFrame' {
			number_value(0)
		}
		'clearTimeout', 'clearInterval', 'cancelAnimationFrame', 'alert' {
			undefined_value()
		}
		'confirm' {
			bool_value(false)
		}
		'prompt' {
			null_value()
		}
		'import' {
			error('dynamic import requires runtime')
		}
		'fetch' {
			error('fetch requires runtime')
		}
		'eval' {
			error('eval requires runtime')
		}
		else {
			error('unsupported global ${name}')
		}
	}
}

fn (mut runtime Runtime) eval_builtin(args []Expr) !Value {
	values := runtime.eval_argument_values(args)!
	if values.len == 0 || values[0].kind != .str {
		return if values.len == 0 { undefined_value() } else { values[0] }
	}
	return runtime.eval_direct_source_text(values[0].text)
}

fn (mut runtime Runtime) eval_direct_source_text(source string) !Value {
	program := parse(source) or { return runtime.throw_syntax_error(err.msg()) }
	result := runtime.eval_source_text(source)!
	if !runtime.throwing {
		runtime.mark_eval_var_bindings(program.stmts)
	}
	return result
}

fn (mut runtime Runtime) eval_source_text(source string) !Value {
	fast := eval_fast_regexp_literal(source)
	if fast.handled {
		return fast.value
	}
	program := parse(source) or { return runtime.throw_syntax_error(err.msg()) }
	saved_annex_b_param_blocked := runtime.annex_b_param_blocked.clone()
	runtime.annex_b_param_blocked = map[string]bool{}
	runtime.predeclare_annex_b_functions(program.stmts)
	runtime.hoist_functions(program.stmts)
	mut last := undefined_value()
	for stmt in program.stmts {
		runtime.tick()!
		last = runtime.eval_stmt(stmt) or {
			runtime.annex_b_param_blocked = saved_annex_b_param_blocked.clone()
			return err
		}
		if runtime.returning {
			runtime.annex_b_param_blocked = saved_annex_b_param_blocked.clone()
			return error('return outside function')
		}
		if runtime.breaking {
			runtime.annex_b_param_blocked = saved_annex_b_param_blocked.clone()
			return error('break outside loop')
		}
		if runtime.continuing {
			runtime.annex_b_param_blocked = saved_annex_b_param_blocked.clone()
			return error('continue outside loop')
		}
		if runtime.throwing {
			break
		}
	}
	runtime.annex_b_param_blocked = saved_annex_b_param_blocked.clone()
	return last
}

fn (mut runtime Runtime) eval_script_source_text(source string) !Value {
	program := parse(source) or { return runtime.throw_syntax_error(err.msg()) }
	for name in lexical_declared_names(program.stmts) {
		if runtime.scopes.len > 0 {
			if _ := runtime.scopes[0].values[name] {
				if !(runtime.eval_var_bindings[name] or { false }) {
					return runtime.throw_syntax_error('lexical declaration collides with global var ${name}')
				}
			}
		}
	}
	return runtime.eval_source_text(source)
}

fn (mut runtime Runtime) mark_eval_var_bindings(body []Stmt) {
	for name in var_declared_names(body) {
		runtime.eval_var_bindings[name] = true
	}
	mut annex_names := []string{}
	append_annex_b_function_names(mut annex_names, body, [])
	for name in annex_names {
		runtime.eval_var_bindings[name] = true
	}
}

fn global_native_function(name string) Value {
	if cached := cached_global_native_function(name) {
		return cached
	}
	return native_function_value('Global.${name}', 0)
}

fn (mut runtime Runtime) call_string_static(name string, args []Expr) !Value {
	return runtime.call_string_static_values(name, runtime.eval_argument_values(args)!)
}

fn (mut runtime Runtime) call_string_static_values(name string, values []Value) !Value {
	match name {
		'fromCharCode' {
			return string_value(string_from_char_codes(values))
		}
		'fromCodePoint' {
			return string_value(string_from_code_points(values)!)
		}
		'raw' {
			return runtime.string_raw_values(values)
		}
		else {
			return error('unsupported String.${name}')
		}
	}
}

fn parse_int_radix_arg(values []Value) Value {
	if values.len < 2 {
		return undefined_value()
	}
	return values[1]
}

fn (mut runtime Runtime) parse_int_radix_argument(values []Value) !Value {
	if values.len < 2 {
		return undefined_value()
	}
	number := runtime.to_number_value(values[1])!
	if runtime.throwing {
		return undefined_value()
	}
	return number_value(number)
}
