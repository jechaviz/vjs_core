module veloscript_core

import math

struct RelationalComparison {
	defined bool
	value   bool
}

fn (mut runtime Runtime) unary(expr Expr) !Value {
	if expr.value == 'post++' {
		return runtime.postfix_update(expr.args[0], '+=')!
	}
	if expr.value == 'post--' {
		return runtime.postfix_update(expr.args[0], '-=')!
	}
	if expr.value == 'typeof' {
		if expr.args[0].kind == .identifier && !runtime.has_binding_runtime(expr.args[0].value) {
			return string_value('undefined')
		}
		value := runtime.eval_expr(expr.args[0]) or { return string_value('undefined') }
		if runtime.throwing {
			return undefined_value()
		}
		return string_value(typeof_value(value))
	}
	if expr.value == 'void' {
		runtime.eval_expr(expr.args[0])!
		return undefined_value()
	}
	if expr.value == 'delete' {
		return runtime.delete_target(expr.args[0])
	}
	if expr.value == 'await' {
		return runtime.await_value(runtime.eval_expr(expr.args[0])!)!
	}
	value := runtime.eval_expr(expr.args[0])!
	return match expr.value {
		'!' {
			bool_value(!value.truthy())
		}
		'-' {
			if value.kind == .bigint {
				bigint_negate_value(value)
			} else {
				number := runtime.to_number_value(value)!
				if runtime.throwing {
					undefined_value()
				} else {
					number_value(-number)
				}
			}
		}
		'+' {
			number := runtime.to_number_value(value)!
			if runtime.throwing {
				undefined_value()
			} else {
				number_value(number)
			}
		}
		'~' {
			runtime.bitwise_not_runtime_value(value)!
		}
		else {
			error('unsupported unary operator ${expr.value}')
		}
	}
}

fn bigint_negate_value(value Value) Value {
	if value.text == '0' {
		return value
	}
	if value.text.starts_with('-') {
		return bigint_value(value.text[1..])
	}
	return bigint_value('-${value.text}')
}

fn typeof_value(value Value) string {
	if has_is_html_dda_slot(value) {
		return 'undefined'
	}
	return match value.kind {
		.undefined { 'undefined' }
		.null { 'object' }
		.boolean { 'boolean' }
		.number { 'number' }
		.bigint { 'bigint' }
		.str { 'string' }
		.symbol { 'symbol' }
		.func, .native_func { 'function' }
		else { 'object' }
	}
}

fn (mut runtime Runtime) binary(expr Expr) !Value {
	left := runtime.eval_expr(expr.args[0])!
	match expr.value {
		'&&' {
			if !left.truthy() {
				return left
			}
			return runtime.eval_expr(expr.args[1])!
		}
		'||' {
			if left.truthy() {
				return left
			}
			return runtime.eval_expr(expr.args[1])!
		}
		'??' {
			if left.kind != .undefined && left.kind != .null {
				return left
			}
			return runtime.eval_expr(expr.args[1])!
		}
		else {}
	}

	right := runtime.eval_expr(expr.args[1])!
	if expr.value == 'in' && right.kind == .proxy {
		return runtime.proxy_in_operator(left, right)!
	}
	if expr.value == 'instanceof' {
		return runtime.instanceof_value(left, right)!
	}
	return runtime.binary_values(expr.value, left, right)
}

fn (mut runtime Runtime) binary_values(op string, left Value, right Value) !Value {
	if op == '+' {
		return runtime.binary_plus_value(left, right)
	}
	if op in ['<', '<=', '>', '>='] {
		return runtime.relational_value(op, left, right)
	}
	if op == 'in' {
		return runtime.in_operator_value(left, right)
	}
	if op in ['&', '|', '^', '<<', '>>', '>>>'] {
		return runtime.bitwise_binary_runtime_values(op, left, right)
	}
	return binary_values(op, left, right)
}

fn (mut runtime Runtime) binary_plus_value(left Value, right Value) !Value {
	left_primitive := runtime.to_primitive_value(left, 'default')!
	if runtime.throwing {
		return undefined_value()
	}
	right_primitive := runtime.to_primitive_value(right, 'default')!
	if runtime.throwing {
		return undefined_value()
	}
	if left_primitive.kind == .str || right_primitive.kind == .str {
		left_text := runtime.to_js_string_value(left_primitive)!
		if runtime.throwing {
			return undefined_value()
		}
		right_text := runtime.to_js_string_value(right_primitive)!
		if runtime.throwing {
			return undefined_value()
		}
		return string_value(left_text + right_text)
	}
	if left_primitive.kind == .bigint || right_primitive.kind == .bigint {
		return bigint_binary_values(left_primitive, right_primitive, '+')!
	}
	left_number := runtime.to_number_value(left_primitive)!
	if runtime.throwing {
		return undefined_value()
	}
	right_number := runtime.to_number_value(right_primitive)!
	if runtime.throwing {
		return undefined_value()
	}
	return number_value(left_number + right_number)
}

fn (mut runtime Runtime) relational_value(op string, left Value, right Value) !Value {
	comparison := match op {
		'<' {
			runtime.abstract_relational_less(left, right)!
		}
		'>' {
			runtime.abstract_relational_less(right, left)!
		}
		'<=' {
			runtime.abstract_relational_less(right, left)!
		}
		'>=' {
			runtime.abstract_relational_less(left, right)!
		}
		else {
			RelationalComparison{
				defined: false
			}
		}
	}

	if !comparison.defined {
		return bool_value(false)
	}
	if op == '<=' || op == '>=' {
		return bool_value(!comparison.value)
	}
	return bool_value(comparison.value)
}

fn (mut runtime Runtime) abstract_relational_less(left Value, right Value) !RelationalComparison {
	left_primitive := runtime.to_primitive_value(left, 'number')!
	if runtime.throwing {
		return RelationalComparison{
			defined: false
		}
	}
	right_primitive := runtime.to_primitive_value(right, 'number')!
	if runtime.throwing {
		return RelationalComparison{
			defined: false
		}
	}
	if left_primitive.kind == .str && right_primitive.kind == .str {
		return RelationalComparison{
			defined: true
			value:   array_sort_default_key_less(left_primitive.text, right_primitive.text)
		}
	}
	if left_primitive.kind == .bigint || right_primitive.kind == .bigint {
		return abstract_bigint_relational_less(left_primitive, right_primitive)!
	}
	left_number := runtime.to_number_value(left_primitive)!
	if runtime.throwing {
		return RelationalComparison{
			defined: false
		}
	}
	right_number := runtime.to_number_value(right_primitive)!
	if runtime.throwing || is_nan_number(left_number) || is_nan_number(right_number) {
		return RelationalComparison{
			defined: false
		}
	}
	return RelationalComparison{
		defined: true
		value:   left_number < right_number
	}
}

fn (mut runtime Runtime) in_operator_value(left Value, right Value) !Value {
	if right.kind == .proxy {
		return runtime.proxy_in_operator(left, right)!
	}
	if right.kind != .object && right.kind != .array && right.kind != .func
		&& right.kind != .native_func && right.kind != .date {
		return error('right side of in is not an object')
	}
	key := runtime.property_key_value(left)!
	if runtime.throwing {
		return undefined_value()
	}
	return bool_value(runtime.has_property_runtime(right, key)!)
}

fn abstract_bigint_relational_less(left Value, right Value) !RelationalComparison {
	left_operand := bigint_relational_operand(left) or {
		return RelationalComparison{
			defined: false
		}
	}
	right_operand := bigint_relational_operand(right) or {
		return RelationalComparison{
			defined: false
		}
	}
	if left_operand.kind == .bigint && right_operand.kind == .bigint {
		return RelationalComparison{
			defined: true
			value:   bigint_decimal_compare_text(left_operand.text, right_operand.text) < 0
		}
	}
	if left_operand.kind == .number || right_operand.kind == .number {
		left_number := relational_number(left_operand)
		right_number := relational_number(right_operand)
		if is_nan_number(left_number) || is_nan_number(right_number) {
			return RelationalComparison{
				defined: false
			}
		}
		return RelationalComparison{
			defined: true
			value:   left_number < right_number
		}
	}
	return RelationalComparison{
		defined: true
		value:   bigint_decimal_compare_text(left_operand.text, right_operand.text) < 0
	}
}

fn bigint_relational_operand(value Value) ?Value {
	if value.kind == .str {
		return bigint_constructor_value(value) or { return none }
	}
	return value
}

fn binary_values(op string, left Value, right Value) !Value {
	return match op {
		'+' {
			if left.kind == .str || right.kind == .str {
				string_value(left.display() + right.display())
			} else if left.kind == .bigint || right.kind == .bigint {
				bigint_binary_values(left, right, '+')!
			} else {
				number_value(left.number + right.number)
			}
		}
		'-' {
			if left.kind == .bigint || right.kind == .bigint {
				bigint_binary_values(left, right, '-')!
			} else {
				number_value(to_number(left) - to_number(right))
			}
		}
		'*' {
			if left.kind == .bigint || right.kind == .bigint {
				bigint_binary_values(left, right, '*')!
			} else {
				number_value(to_number(left) * to_number(right))
			}
		}
		'**' {
			if left.kind == .bigint || right.kind == .bigint {
				bigint_binary_values(left, right, '**')!
			} else {
				number_value(math.pow(to_number(left), to_number(right)))
			}
		}
		'/' {
			if left.kind == .bigint || right.kind == .bigint {
				bigint_binary_values(left, right, '/')!
			} else {
				number_value(to_number(left) / to_number(right))
			}
		}
		'%' {
			if left.kind == .bigint || right.kind == .bigint {
				bigint_binary_values(left, right, '%')!
			} else {
				number_value(math.fmod(to_number(left), to_number(right)))
			}
		}
		'&', '|', '^', '<<', '>>', '>>>' {
			bitwise_binary_values(op, left, right)!
		}
		'<' {
			relational_value('<', left, right)!
		}
		'<=' {
			relational_value('<=', left, right)!
		}
		'>' {
			relational_value('>', left, right)!
		}
		'>=' {
			relational_value('>=', left, right)!
		}
		'in' {
			if right.kind != .object && right.kind != .array && right.kind != .func
				&& right.kind != .native_func && right.kind != .proxy {
				return error('right side of in is not an object')
			}
			bool_value(has_property(right, left.display()))
		}
		'instanceof' {
			bool_value(instanceof_match(left, right))
		}
		'==' {
			bool_value(loose_equal(left, right))
		}
		'!=' {
			bool_value(!loose_equal(left, right))
		}
		'===' {
			bool_value(strict_equal(left, right))
		}
		'!==' {
			bool_value(!strict_equal(left, right))
		}
		else {
			error('unsupported binary operator ${op}')
		}
	}
}

fn relational_value(op string, left Value, right Value) !Value {
	if left.kind == .bigint || right.kind == .bigint {
		return bool_value(bigint_relational(op, left, right)!)
	}
	return bool_value(match op {
		'<' { to_number(left) < to_number(right) }
		'<=' { to_number(left) <= to_number(right) }
		'>' { to_number(left) > to_number(right) }
		'>=' { to_number(left) >= to_number(right) }
		else { false }
	})
}

fn bigint_relational(op string, left Value, right Value) !bool {
	if left.kind == .bigint && right.kind == .bigint {
		left_int := to_bigint_i64(left)!
		right_int := to_bigint_i64(right)!
		return match op {
			'<' { left_int < right_int }
			'<=' { left_int <= right_int }
			'>' { left_int > right_int }
			'>=' { left_int >= right_int }
			else { false }
		}
	}
	left_number := relational_number(left)
	right_number := relational_number(right)
	if is_nan_number(left_number) || is_nan_number(right_number) {
		return false
	}
	return match op {
		'<' { left_number < right_number }
		'<=' { left_number <= right_number }
		'>' { left_number > right_number }
		'>=' { left_number >= right_number }
		else { false }
	}
}

fn relational_number(value Value) f64 {
	if value.kind == .bigint {
		return value.text.f64()
	}
	return to_number(value)
}

fn instanceof_match(left Value, right Value) bool {
	if temporal_instanceof_prototype_chain(left, right) {
		return true
	}
	if left.kind in [.func, .native_func] && right.kind == .native_func
		&& right.text == 'Global.Function' {
		return true
	}
	if left.kind in [.func, .native_func] && right.kind == .func && right.text == 'Function' {
		return true
	}
	if left.kind == .date && right.kind == .native_func && right.text == 'Global.Date' {
		return true
	}
	if left.kind == .date && right.kind == .func && right.text == 'Date' {
		return true
	}
	if left.kind == .regexp && right.kind == .native_func && right.text == 'Global.RegExp' {
		return true
	}
	if left.kind == .regexp && right.kind == .func && right.text == 'RegExp' {
		return true
	}
	if (left.kind == .object || left.kind == .array) && left.text != '' {
		if right.kind == .func && left.text == right.text {
			return true
		}
		if right.kind == .native_func && right.text == 'Global.${left.text}' {
			return true
		}
		if right.kind == .native_func && right.text == 'Global.Error'
			&& is_error_constructor(left.text) {
			return true
		}
	}
	if left.kind == .object || left.kind == .array {
		if ((right.kind == .func && right.text == 'Object')
			|| (right.kind == .native_func && right.text == 'Global.Object'))
			&& !object_property_lookup(left, null_prototype_object_key).truthy() {
			return true
		}
		constructor := object_property_lookup(left, 'constructor')
		if right.kind == .native_func && right.text == 'Global.Iterator'
			&& constructor_extends_native_iterator(constructor) {
			return true
		}
		if constructor.kind != .undefined && strict_equal(constructor, right) {
			return true
		}
	}
	if left.kind == .promise {
		constructor := object_property_lookup(left, 'constructor')
		if constructor.kind != .undefined && strict_equal(constructor, right) {
			return true
		}
		if right.kind == .func && right.text in ['Object', 'Promise'] {
			return true
		}
		if right.kind == .native_func && right.text == 'Global.Object' {
			return true
		}
	}
	if left.kind == .set && left.text == '' {
		constructor := object_property_lookup(left, 'constructor')
		if constructor.kind != .undefined && strict_equal(constructor, right) {
			return true
		}
		if right.kind == .func && right.text == 'Set' {
			return true
		}
	}
	return false
}

fn (mut runtime Runtime) instanceof_value(left Value, right Value) !Value {
	method := object_property_lookup(right, property_key(symbol_has_instance_value()))
	if is_callable(method) {
		return bool_value(runtime.call_callable_value(method, [left], right)!.truthy())
	}
	return bool_value(instanceof_match(left, right))
}

fn strict_equal(left Value, right Value) bool {
	if left.kind != right.kind {
		return false
	}
	if left.kind == .number {
		return left.number == right.number
	}
	if left.kind == .promise || left.kind == .native_func {
		return left.text == right.text && left.number == right.number
	}
	if left.kind == .func {
		if same_function_identity(left, right) {
			return true
		}
		return function_identity(left) == none && function_identity(right) == none
			&& left.display() == right.display()
	}
	if left.kind in [.set, .map] {
		return same_collection_identity(left, right)
	}
	if is_array_buffer_value(left) || is_array_buffer_value(right) {
		if same_array_buffer_identity(left, right) {
			return true
		}
		if array_buffer_identity(left) != none || array_buffer_identity(right) != none {
			return false
		}
	}
	if left.kind in [.object, .array] {
		if same_value_identity(left, right) {
			return true
		}
		if value_identity(left) != none || value_identity(right) != none {
			return false
		}
	}
	return left.display() == right.display()
}

fn loose_equal(left Value, right Value) bool {
	if strict_equal(left, right) {
		return true
	}
	if (has_is_html_dda_slot(left) && right.is_nullish())
		|| (left.is_nullish() && has_is_html_dda_slot(right)) {
		return true
	}
	if (left.kind == .undefined && right.kind == .null)
		|| (left.kind == .null && right.kind == .undefined) {
		return true
	}
	if left.kind == .bigint && right.kind == .number {
		return loose_equal_bigint_number(left, right)
	}
	if left.kind == .number && right.kind == .bigint {
		return loose_equal_bigint_number(right, left)
	}
	if left.kind == .number && right.kind == .str {
		return left.number == right.text.f64()
	}
	if left.kind == .str && right.kind == .number {
		return left.text.f64() == right.number
	}
	return false
}

fn loose_equal_bigint_number(bigint Value, number Value) bool {
	if !is_integer_number(number.number) {
		return false
	}
	bigint_int := to_bigint_i64(bigint) or { return false }
	return f64(bigint_int) == number.number
}
