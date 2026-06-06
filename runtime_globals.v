module veloscript_core

import math

const js_max_safe_integer = 9007199254740991.0
const js_max_array_length = 4294967295.0

fn is_global_builtin(name string) bool {
	if is_runtime_coercive_global_builtin(name) {
		return true
	}
	return match name {
		'Function', 'Object', 'Array', 'Symbol', 'Boolean', 'Date', 'RegExp', 'Iterator', 'Proxy',
		'setTimeout', 'import', 'eval' {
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
	if name == 'setTimeout' {
		return runtime.call_global_set_timeout_values(runtime.eval_argument_values(args)!)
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
		'import' {
			error('dynamic import requires runtime')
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

fn to_number(value Value) f64 {
	return match value.kind {
		.undefined {
			math.nan()
		}
		.null {
			0.0
		}
		.boolean {
			if value.boolean {
				1.0
			} else {
				0.0
			}
		}
		.number {
			value.number
		}
		.bigint {
			bigint_decimal_integer_to_f64(value.text)
		}
		.str {
			number_from_text(value.text)
		}
		else {
			math.nan()
		}
	}
}

fn to_js_string(value Value) string {
	return match value.kind {
		.undefined {
			'undefined'
		}
		.null {
			'null'
		}
		.boolean {
			if value.boolean {
				'true'
			} else {
				'false'
			}
		}
		.number {
			trim_number(value.number)
		}
		.bigint {
			value.text
		}
		.str {
			value.text
		}
		.symbol {
			symbol_to_string_text(value)
		}
		else {
			value.display()
		}
	}
}

fn number_from_text(text string) f64 {
	clean := js_trim_whitespace(text)
	if clean == '' {
		return 0.0
	}
	if clean == 'Infinity' || clean == '+Infinity' {
		return math.inf(1)
	}
	if clean == '-Infinity' {
		return math.inf(-1)
	}
	if prefixed := number_from_prefixed_text(clean) {
		return prefixed
	}
	if !is_full_number(clean) {
		return math.nan()
	}
	return clean.f64()
}

fn number_from_prefixed_text(text string) ?f64 {
	mut index := 0
	mut sign := 1.0
	if text[index] == `+` || text[index] == `-` {
		if text[index] == `-` {
			sign = -1.0
		}
		index++
	}
	if index + 2 >= text.len || text[index] != `0` {
		return none
	}
	prefix := text[index + 1]
	radix := match prefix {
		`x`, `X` { 16 }
		`b`, `B` { 2 }
		`o`, `O` { 8 }
		else { return none }
	}

	start := index + 2
	mut value := 0.0
	for cursor in start .. text.len {
		digit := parse_int_digit_value(text[cursor])
		if digit < 0 || digit >= radix {
			return none
		}
		value = value * f64(radix) + f64(digit)
	}
	return sign * value
}

fn parse_int_value(text string, radix_value Value) f64 {
	clean := text.trim_space()
	if clean == '' {
		return math.nan()
	}
	mut index := 0
	mut sign := 1.0
	if clean[index] == `+` || clean[index] == `-` {
		if clean[index] == `-` {
			sign = -1.0
		}
		index++
	}
	mut radix := parse_int_radix(radix_value)
	infer_radix := radix == 0
	if !infer_radix && (radix < 2 || radix > 36) {
		return math.nan()
	}
	if index + 1 < clean.len && clean[index] == `0`
		&& (clean[index + 1] == `x` || clean[index + 1] == `X`) && (infer_radix || radix == 16) {
		index += 2
		if infer_radix {
			radix = 16
		}
	} else if infer_radix {
		radix = 10
	}
	start := index
	mut result := 0.0
	for index < clean.len {
		digit := parse_int_digit_value(clean[index])
		if digit < 0 || digit >= radix {
			break
		}
		result = result * f64(radix) + f64(digit)
		index++
	}
	if index == start {
		return math.nan()
	}
	return sign * result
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

fn parse_int_radix(value Value) int {
	if value.kind == .undefined {
		return 0
	}
	return int(to_int32_value(value))
}

fn parse_int_digit_value(ch u8) int {
	if ch >= `0` && ch <= `9` {
		return int(ch - `0`)
	}
	if ch >= `a` && ch <= `z` {
		return int(ch - `a`) + 10
	}
	if ch >= `A` && ch <= `Z` {
		return int(ch - `A`) + 10
	}
	return -1
}

fn parse_float_value(text string) f64 {
	clean := text.trim_space()
	if clean == '' {
		return math.nan()
	}
	mut index := 0
	mut sign := 1.0
	if clean[index] == `+` || clean[index] == `-` {
		if clean[index] == `-` {
			sign = -1.0
		}
		index++
	}
	if clean[index..].starts_with('Infinity') {
		return sign * math.inf(1)
	}
	digit_start := index
	for index < clean.len && clean[index] >= `0` && clean[index] <= `9` {
		index++
	}
	if index < clean.len && clean[index] == `.` {
		index++
		for index < clean.len && clean[index] >= `0` && clean[index] <= `9` {
			index++
		}
	}
	if index == digit_start || (index == digit_start + 1 && clean[digit_start] == `.`) {
		return math.nan()
	}
	if index < clean.len && (clean[index] == `e` || clean[index] == `E`) {
		exp_start := index
		index++
		if index < clean.len && (clean[index] == `+` || clean[index] == `-`) {
			index++
		}
		exp_digits := index
		for index < clean.len && clean[index] >= `0` && clean[index] <= `9` {
			index++
		}
		if index == exp_digits {
			index = exp_start
		}
	}
	return clean[..index].f64()
}

fn is_full_number(text string) bool {
	mut index := 0
	if text[index] == `+` || text[index] == `-` {
		index++
	}
	digits_start := index
	for index < text.len && text[index] >= `0` && text[index] <= `9` {
		index++
	}
	if index < text.len && text[index] == `.` {
		index++
		for index < text.len && text[index] >= `0` && text[index] <= `9` {
			index++
		}
	}
	if index == digits_start || (index == digits_start + 1 && text[digits_start] == `.`) {
		return false
	}
	if index < text.len && (text[index] == `e` || text[index] == `E`) {
		index++
		if index < text.len && (text[index] == `+` || text[index] == `-`) {
			index++
		}
		exp_start := index
		for index < text.len && text[index] >= `0` && text[index] <= `9` {
			index++
		}
		if index == exp_start {
			return false
		}
	}
	return index == text.len
}

fn is_nan_number(value f64) bool {
	return value != value
}

fn is_finite_number(value f64) bool {
	return !is_nan_number(value) && value != math.inf(1) && value != math.inf(-1)
}

fn is_integer_number(value f64) bool {
	return is_finite_number(value) && value == math.trunc(value)
}

fn is_safe_integer_number(value f64) bool {
	return is_integer_number(value) && value >= -js_max_safe_integer && value <= js_max_safe_integer
}
