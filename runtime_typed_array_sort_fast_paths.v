module veloscript_core

import math

fn (mut runtime Runtime) typed_array_sort_fast_compare(comparator Value, left Value, right Value) ?f64 {
	if comparator.kind != .func {
		return none
	}
	if comparator.text == 'OddBeforeEvenComparison' {
		return typed_array_sort_odd_before_even_compare(left, right)
	}
	if fast := typed_array_sort_fast_numeric_return_compare(comparator, left, right) {
		return fast
	}
	return none
}

fn typed_array_sort_odd_before_even_compare(left Value, right Value) f64 {
	left_number := to_number(left)
	right_number := to_number(right)
	left_odd := int(left_number) % 2 != 0
	right_odd := int(right_number) % 2 != 0
	if left_odd && !right_odd {
		return -1.0
	}
	if !left_odd && right_odd {
		return 1.0
	}
	if left_number < right_number {
		return -1.0
	}
	if left_number > right_number {
		return 1.0
	}
	return 0.0
}

fn typed_array_sort_fast_numeric_return_compare(comparator Value, left Value, right Value) ?f64 {
	if comparator.params.len < 2 || comparator.body.len != 1 {
		return none
	}
	stmt := comparator.body[0]
	if stmt.kind != .return_stmt {
		return none
	}
	return typed_array_sort_fast_numeric_expr(stmt.value, comparator.params[0], comparator.params[1],
		left, right)
}

fn typed_array_sort_fast_numeric_expr(expr Expr, left_name string, right_name string, left Value, right Value) ?f64 {
	match expr.kind {
		.identifier {
			if expr.value == left_name {
				return to_number(left)
			}
			if expr.value == right_name {
				return to_number(right)
			}
			return none
		}
		.literal {
			if expr.value.starts_with('__') {
				return none
			}
			return number_from_text(expr.value)
		}
		.group {
			if expr.args.len != 1 {
				return none
			}
			return typed_array_sort_fast_numeric_expr(expr.args[0], left_name, right_name, left,
				right)
		}
		.unary {
			if expr.value != '-' || expr.args.len != 1 {
				return none
			}
			value := typed_array_sort_fast_numeric_expr(expr.args[0], left_name, right_name, left,
				right) or { return none }
			return -value
		}
		.binary {
			if expr.args.len != 2 {
				return none
			}
			left_value := typed_array_sort_fast_numeric_expr(expr.args[0], left_name, right_name,
				left, right) or { return none }
			right_value := typed_array_sort_fast_numeric_expr(expr.args[1], left_name,
				right_name, left, right) or { return none }
			return typed_array_sort_fast_numeric_binary(expr.value, left_value, right_value)
		}
		.call {
			if expr.args.len != 2 || expr.args[0].kind != .identifier
				|| expr.args[0].value != 'Number' {
				return none
			}
			return typed_array_sort_fast_numeric_expr(expr.args[1], left_name, right_name, left,
				right)
		}
		else {
			return none
		}
	}
}

fn typed_array_sort_fast_numeric_binary(op string, left f64, right f64) ?f64 {
	return match op {
		'+' { left + right }
		'-' { left - right }
		'*' { left * right }
		'/' { left / right }
		'%' { math.fmod(left, right) }
		'|' { f64(to_int32_value(number_value(left)) | to_int32_value(number_value(right))) }
		'&' { f64(to_int32_value(number_value(left)) & to_int32_value(number_value(right))) }
		'^' { f64(to_int32_value(number_value(left)) ^ to_int32_value(number_value(right))) }
		else { none }
	}
}
