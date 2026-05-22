module veloscript_core

import math

fn (mut runtime Runtime) call_string_prototype_value_method(name string, text string, values []Value) !Value {
	if is_string_html_method(name) {
		return runtime.string_html_value(name, text, values)
	}
	return match name {
		'substr' {
			runtime.string_substr_value(text, values)!
		}
		'trimStart', 'trimLeft' {
			string_value(trim_string_start(text))
		}
		'trimEnd', 'trimRight' {
			string_value(trim_string_end(text))
		}
		'trim' {
			string_value(text.trim_space())
		}
		'toString', 'valueOf' {
			string_value(text)
		}
		else {
			error('unsupported String.prototype.${name}')
		}
	}
}

fn (mut runtime Runtime) string_substr_value(text string, values []Value) !Value {
	start_value := if values.len > 0 { values[0] } else { undefined_value() }
	start := runtime.string_to_integer_or_default(start_value, 0.0, false, false)!
	if runtime.throwing {
		return undefined_value()
	}
	length := string_utf16_len_fast(text)
	length_value := if values.len > 1 { values[1] } else { undefined_value() }
	count := runtime.string_to_integer_or_default(length_value, f64(length), true, false)!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.guarded_string_value(substr_string(text, start, count),
		'String.prototype.substr')!
}

fn (mut runtime Runtime) string_to_integer_or_default(value Value, default_value f64, undefined_uses_default bool, nan_uses_default bool) !f64 {
	if undefined_uses_default && value.kind == .undefined {
		return default_value
	}
	number := runtime.to_number_value(value)!
	if runtime.throwing {
		return 0.0
	}
	if is_nan_number(number) {
		return if nan_uses_default { default_value } else { 0.0 }
	}
	if number == 0 {
		return 0.0
	}
	if !is_finite_number(number) {
		return number
	}
	return math.trunc(number)
}
