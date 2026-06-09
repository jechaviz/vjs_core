module veloscript_core

import math

fn number_constructor_is_lazy(value Value) bool {
	return value.kind == .native_func && value.text == 'Global.Number'
}

fn number_constructor_static_property_value(key string) Value {
	match key {
		'EPSILON' { return number_value(math.epsilon) }
		'MAX_SAFE_INTEGER' { return number_value(js_max_safe_integer) }
		'MAX_VALUE' { return number_value(math.max_f64) }
		'MIN_SAFE_INTEGER' { return number_value(-js_max_safe_integer) }
		'MIN_VALUE' { return number_value(number_min_value()) }
		'NEGATIVE_INFINITY' { return negative_infinity_value() }
		'NaN' { return nan_value() }
		'POSITIVE_INFINITY' { return positive_infinity_value() }
		'prototype' { return builtin_number_prototype_reference() }
		else {}
	}

	if key == 'parseFloat' || key == 'parseInt' {
		return global_native_function(key)
	}
	if number_constructor_static_method_name(key) {
		return static_native_function('Number', key)
	}
	return undefined_value()
}

fn number_constructor_static_has_property(key string) bool {
	return number_constructor_static_property_name(key)
}

fn number_constructor_static_property_name(key string) bool {
	return match key {
		'EPSILON', 'MAX_SAFE_INTEGER', 'MAX_VALUE', 'MIN_SAFE_INTEGER', 'MIN_VALUE',
		'NEGATIVE_INFINITY', 'NaN', 'POSITIVE_INFINITY', 'prototype' {
			true
		}
		else {
			number_constructor_static_method_name(key)
		}
	}
}

fn number_constructor_readonly_property_name(key string) bool {
	return match key {
		'EPSILON', 'MAX_SAFE_INTEGER', 'MAX_VALUE', 'MIN_SAFE_INTEGER', 'MIN_VALUE',
		'NEGATIVE_INFINITY', 'NaN', 'POSITIVE_INFINITY', 'prototype' {
			true
		}
		else {
			false
		}
	}
}

fn number_constructor_static_method_names() []string {
	return ['isFinite', 'isInteger', 'isNaN', 'isSafeInteger', 'parseFloat', 'parseInt']
}

fn number_constructor_static_property_names() []string {
	return [
		'EPSILON',
		'MAX_SAFE_INTEGER',
		'MAX_VALUE',
		'MIN_SAFE_INTEGER',
		'MIN_VALUE',
		'NEGATIVE_INFINITY',
		'NaN',
		'POSITIVE_INFINITY',
		'prototype',
		'isFinite',
		'isInteger',
		'isNaN',
		'isSafeInteger',
		'parseFloat',
		'parseInt',
	]
}
