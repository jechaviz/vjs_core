module veloscript_core

fn is_runtime_coercive_global_builtin(name string) bool {
	return match name {
		'Number', 'BigInt', 'String', 'parseInt', 'parseFloat', 'isNaN', 'isFinite', 'encodeURI',
		'decodeURI', 'encodeURIComponent', 'decodeURIComponent', 'escape', 'unescape' {
			true
		}
		else {
			is_error_constructor(name)
		}
	}
}

fn (mut runtime Runtime) call_runtime_coercive_global_builtin_values(name string, values []Value) !Value {
	value := if values.len > 0 { values[0] } else { undefined_value() }
	return match name {
		'Number' {
			if values.len == 0 {
				return number_value(0.0)
			}
			if value.kind == .bigint {
				number_value(to_number(value))
			} else {
				number := runtime.to_number_value(value)!
				if runtime.throwing {
					return undefined_value()
				}
				number_value(number)
			}
		}
		'BigInt' {
			runtime.bigint_constructor_value_js(value)!
		}
		'String' {
			if value.kind == .symbol {
				return string_value(symbol_to_string_text(value))
			}
			string_value(runtime.to_js_string_value(value)!)
		}
		'parseInt' {
			text := runtime.to_js_string_value(value)!
			if runtime.throwing {
				return undefined_value()
			}
			radix := runtime.parse_int_radix_argument(values)!
			if runtime.throwing {
				return undefined_value()
			}
			number_value(parse_int_value(text, radix))
		}
		'parseFloat' {
			text := runtime.to_js_string_value(value)!
			if runtime.throwing {
				return undefined_value()
			}
			number_value(parse_float_value(text))
		}
		'isNaN' {
			number := runtime.to_number_value(value)!
			if runtime.throwing {
				return undefined_value()
			}
			bool_value(is_nan_number(number))
		}
		'isFinite' {
			number := runtime.to_number_value(value)!
			if runtime.throwing {
				return undefined_value()
			}
			bool_value(is_finite_number(number))
		}
		'encodeURI' {
			string_value(encode_uri_string(runtime.to_js_string_value(value)!, false)!)
		}
		'decodeURI' {
			string_value(decode_uri_string(runtime.to_js_string_value(value)!, false)!)
		}
		'encodeURIComponent' {
			string_value(encode_uri_string(runtime.to_js_string_value(value)!, true)!)
		}
		'decodeURIComponent' {
			string_value(decode_uri_string(runtime.to_js_string_value(value)!, true)!)
		}
		'escape' {
			string_value(escape_string(runtime.to_js_string_value(value)!))
		}
		'unescape' {
			string_value(unescape_string(runtime.to_js_string_value(value)!))
		}
		'Error', 'EvalError', 'RangeError', 'ReferenceError', 'SyntaxError', 'TypeError',
		'URIError' {
			runtime.error_object_value_from_constructor_values(error_constructor_function(name),
				values)!
		}
		'AggregateError' {
			runtime.aggregate_error_object_value_from_constructor_values(error_constructor_function('AggregateError'),
				values)!
		}
		'SuppressedError' {
			runtime.suppressed_error_object_value_from_constructor_values(error_constructor_function('SuppressedError'),
				values)!
		}
		else {
			call_global_builtin_values(name, values)!
		}
	}
}
