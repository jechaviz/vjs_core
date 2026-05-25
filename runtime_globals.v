module veloscript_core

import encoding.utf8
import math

const js_max_safe_integer = 9007199254740991.0
const uri_hex_digits = '0123456789ABCDEF'

fn is_global_builtin(name string) bool {
	return name in ['Function', 'Object', 'Array', 'Number', 'BigInt', 'String', 'Symbol', 'Boolean',
		'Error', 'AggregateError', 'EvalError', 'RangeError', 'ReferenceError', 'SyntaxError',
		'TypeError', 'URIError', 'SuppressedError', 'RegExp', 'parseInt', 'parseFloat', 'isNaN',
		'isFinite', 'encodeURI', 'decodeURI', 'encodeURIComponent', 'decodeURIComponent', 'Proxy',
		'escape', 'unescape', 'import', 'eval']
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
	if name == 'Array' {
		return runtime.array_constructor_values(runtime.eval_argument_values(args)!)
	}
	if name == 'import' {
		values := runtime.eval_argument_values(args)!
		source := if values.len > 0 { values[0].display() } else { '' }
		namespace := runtime.module_namespace(source) or {
			return runtime.settled_promise(string_value(err.msg()), true)
		}
		return runtime.settled_promise(namespace, false)
	}
	if is_runtime_coercive_global_builtin(name) {
		return runtime.call_runtime_coercive_global_builtin_values(name,
			runtime.eval_argument_values(args)!)
	}
	return call_global_builtin_values(name, runtime.eval_argument_values(args)!)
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
		'Error', 'EvalError', 'RangeError', 'ReferenceError', 'SyntaxError', 'TypeError',
		'URIError' {
			error_object_value_from_values(name, values)!
		}
		'AggregateError' {
			aggregate_error_object_value_from_values(values)!
		}
		'SuppressedError' {
			suppressed_error_object_value_from_values(values)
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
	return native_function_value('Global.${name}', 0)
}

fn encode_uri_string(text string, component bool) !string {
	if !utf8.validate_str(text) {
		return error('URI malformed')
	}
	mut out := []u8{cap: text.len}
	for index in 0 .. text.len {
		ch := text[index]
		if is_uri_unescaped_byte(ch) || (!component && is_uri_reserved_or_hash_byte(ch)) {
			out << ch
		} else {
			append_uri_escape(mut out, ch)
		}
	}
	return out.bytestr()
}

fn decode_uri_string(text string, component bool) !string {
	mut out := []u8{cap: text.len}
	mut index := 0
	for index < text.len {
		ch := text[index]
		if ch != `%` {
			out << ch
			index++
			continue
		}
		decoded := uri_percent_byte(text, index)!
		if !component && is_uri_reserved_or_hash_byte(decoded) {
			out << `%`
			out << text[index + 1]
			out << text[index + 2]
		} else {
			out << decoded
		}
		index += 3
	}
	decoded_text := out.bytestr()
	if !utf8.validate_str(decoded_text) {
		return error('URI malformed')
	}
	return decoded_text
}

fn append_uri_escape(mut out []u8, ch u8) {
	out << `%`
	out << uri_hex_digits[ch >> 4]
	out << uri_hex_digits[ch & 0xf]
}

fn uri_percent_byte(text string, index int) !u8 {
	if index + 2 >= text.len {
		return error('URI malformed')
	}
	hi := uri_hex_digit(text[index + 1]) or { return error('URI malformed') }
	lo := uri_hex_digit(text[index + 2]) or { return error('URI malformed') }
	return u8((hi * 16) + lo)
}

fn uri_hex_digit(ch u8) ?int {
	if ch >= `0` && ch <= `9` {
		return int(ch - `0`)
	}
	if ch >= `a` && ch <= `f` {
		return int(ch - `a`) + 10
	}
	if ch >= `A` && ch <= `F` {
		return int(ch - `A`) + 10
	}
	return none
}

fn is_uri_unescaped_byte(ch u8) bool {
	return (ch >= `A` && ch <= `Z`) || (ch >= `a` && ch <= `z`)
		|| (ch >= `0` && ch <= `9`) || ch in [`-`, `_`, `.`, `!`, `~`, `*`, `(`, `)`]
		|| ch == 0x27
}

fn is_uri_reserved_or_hash_byte(ch u8) bool {
	return ch in [`;`, `/`, `?`, `:`, `@`, `&`, `=`, `+`, `$`, `,`, `#`]
}

fn (mut runtime Runtime) call_number_static(name string, args []Expr) !Value {
	if args_match_plain_arity(args, 1)
		&& name in ['isNaN', 'isFinite', 'isInteger', 'isSafeInteger'] {
		value := runtime.eval_expr(args[0])!
		match name {
			'isNaN' {
				return bool_value(value.kind == .number && is_nan_number(value.number))
			}
			'isFinite' {
				return bool_value(value.kind == .number && is_finite_number(value.number))
			}
			'isInteger' {
				return bool_value(value.kind == .number && is_integer_number(value.number))
			}
			'isSafeInteger' {
				return bool_value(value.kind == .number && is_safe_integer_number(value.number))
			}
			else {}
		}
	}
	return call_number_static_values(name, runtime.eval_argument_values(args)!)
}

fn call_number_static_values(name string, values []Value) !Value {
	value := if values.len > 0 { values[0] } else { undefined_value() }
	return match name {
		'isNaN' { bool_value(value.kind == .number && is_nan_number(value.number)) }
		'isFinite' { bool_value(value.kind == .number && is_finite_number(value.number)) }
		'isInteger' { bool_value(value.kind == .number && is_integer_number(value.number)) }
		'isSafeInteger' { bool_value(value.kind == .number && is_safe_integer_number(value.number)) }
		'parseInt' { number_value(parse_int_value(value.display(), parse_int_radix_arg(values))) }
		'parseFloat' { number_value(parse_float_value(value.display())) }
		else { error('unsupported Number.${name}') }
	}
}

fn (mut runtime Runtime) call_string_static(name string, args []Expr) !Value {
	return call_string_static_values(name, runtime.eval_argument_values(args)!)
}

fn call_string_static_values(name string, values []Value) !Value {
	match name {
		'fromCharCode' {
			return string_value(string_from_char_codes(values))
		}
		'fromCodePoint' {
			return string_value(string_from_code_points(values)!)
		}
		'raw' {
			return string_raw_values(values)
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
			value.text.f64()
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
