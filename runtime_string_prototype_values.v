module veloscript_core

import math
import strings

fn (mut runtime Runtime) call_string_prototype_value_method(name string, text string, values []Value) !Value {
	if is_string_html_method(name) {
		return runtime.string_html_value(name, text, values)
	}
	return match name {
		'charAt' {
			index := runtime.string_value_index(values, 0, 0.0)!
			units := utf16_code_units(text)
			if index < 0 || index >= units.len {
				string_value('')
			} else {
				string_value(string_from_utf16_units([units[index]]))
			}
		}
		'charCodeAt' {
			index := runtime.string_value_index(values, 0, 0.0)!
			units := utf16_code_units(text)
			if index < 0 || index >= units.len {
				nan_value()
			} else {
				number_value(units[index])
			}
		}
		'codePointAt' {
			index := runtime.string_value_index(values, 0, 0.0)!
			units := utf16_code_units(text)
			if index < 0 || index >= units.len {
				undefined_value()
			} else {
				number_value(utf16_code_point_at(units, index))
			}
		}
		'at' {
			index := runtime.string_value_index(values, 0, 0.0)!
			units := utf16_code_units(text)
			real_index := relative_index(index, units.len)
			if real_index < 0 || real_index >= units.len {
				undefined_value()
			} else {
				string_value(string_from_utf16_units([units[real_index]]))
			}
		}
		'indexOf' {
			needle := runtime.string_value_arg(values, 0, 'undefined')!
			start := clamp_string_search_offset(runtime.string_value_offset(values, 1, 0.0, false,
				false)!, text.len)
			number_value(string_index_of(text, needle, start))
		}
		'lastIndexOf' {
			needle := runtime.string_value_arg(values, 0, 'undefined')!
			from := clamp_string_search_offset(runtime.string_value_offset(values, 1, math.inf(1),
				true, true)!, text.len)
			number_value(string_last_index_of(text, needle, from))
		}
		'includes' {
			needle := runtime.string_value_search_arg(values, 0, 'includes')!
			if runtime.throwing {
				return undefined_value()
			}
			start := clamp_string_search_offset(runtime.string_value_offset(values, 1, 0.0, false,
				false)!, text.len)
			bool_value(string_index_of(text, needle, start) >= 0)
		}
		'startsWith' {
			needle := runtime.string_value_search_arg(values, 0, 'startsWith')!
			if runtime.throwing {
				return undefined_value()
			}
			start := clamp_string_search_offset(runtime.string_value_offset(values, 1, 0.0, false,
				false)!, text.len)
			bool_value(string_starts_with(text, needle, start))
		}
		'endsWith' {
			needle := runtime.string_value_search_arg(values, 0, 'endsWith')!
			if runtime.throwing {
				return undefined_value()
			}
			end := clamp_string_search_offset(runtime.string_value_offset(values, 1, f64(text.len),
				true, false)!, text.len)
			bool_value(string_ends_with(text, needle, end))
		}
		'slice' {
			start := runtime.string_value_offset(values, 0, 0.0, false, false)!
			end := runtime.string_value_offset(values, 1, f64(text.len), true, false)!
			from := clamp_string_slice_offset(start, text.len)
			to := clamp_string_slice_offset(end, text.len)
			if to < from {
				string_value('')
			} else {
				runtime.guarded_string_value(text[from..to], 'String.prototype.slice')!
			}
		}
		'substr' {
			runtime.string_substr_value(text, values)!
		}
		'substring' {
			start := runtime.string_value_index(values, 0, 0.0)!
			end := runtime.string_value_index(values, 1, f64(text.len))!
			runtime.guarded_string_value(substring_string(text, start, end),
				'String.prototype.substring')!
		}
		'localeCompare' {
			other := runtime.string_value_arg(values, 0, 'undefined')!
			number_value(locale_compare_string(text, other))
		}
		'split' {
			runtime.string_split_values(string_value(text), values)!
		}
		'repeat' {
			count := runtime.string_repeat_value_count(values)!
			if count < 0 {
				return error('repeat count must be non-negative')
			}
			runtime.guard_string_product_bytes(text.len, count, 'String.prototype.repeat')!
			string_value(repeat_string(text, count))
		}
		'padStart' {
			target_len := runtime.string_value_integer(values, 0, 0.0)!
			filler := runtime.string_value_pad_filler(values)!
			if target_len > string_utf16_len(text) && filler != '' {
				runtime.guard_string_product_bytes(max_int(1, filler.len), target_len,
					'String.prototype.padStart')!
			}
			string_value(pad_string(text, target_len, filler, true))
		}
		'padEnd' {
			target_len := runtime.string_value_integer(values, 0, 0.0)!
			filler := runtime.string_value_pad_filler(values)!
			if target_len > string_utf16_len(text) && filler != '' {
				runtime.guard_string_product_bytes(max_int(1, filler.len), target_len,
					'String.prototype.padEnd')!
			}
			string_value(pad_string(text, target_len, filler, false))
		}
		'match' {
			runtime.string_match_values(string_value(text), values)!
		}
		'matchAll' {
			runtime.string_match_all_values(string_value(text), values)!
		}
		'search' {
			runtime.string_search_values(string_value(text), values)!
		}
		'replace' {
			runtime.string_replace_values(string_value(text), values)!
		}
		'replaceAll' {
			runtime.string_replace_all_values(string_value(text), values)!
		}
		'concat' {
			mut out := strings.new_builder(runtime_saturating_product(values.len + 1,
				max_int(text.len, 4), runtime_join_builder_max_capacity))
			out.write_string(text)
			mut total_len := text.len
			for value in values {
				part := runtime.to_js_string_value(value)!
				if runtime.throwing {
					return undefined_value()
				}
				total_len = runtime.guard_string_append_bytes(total_len, part.len,
					'String.prototype.concat')!
				out.write_string(part)
			}
			string_value(out.str())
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
		'toLowerCase', 'toLocaleLowerCase' {
			string_value(text.to_lower())
		}
		'toUpperCase', 'toLocaleUpperCase' {
			string_value(text.to_upper())
		}
		'isWellFormed' {
			bool_value(string_is_well_formed_utf16(text))
		}
		'toWellFormed' {
			string_value(string_to_well_formed_utf16(text))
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

fn (mut runtime Runtime) string_value_index(values []Value, index int, default_value f64) !int {
	number := runtime.string_value_offset(values, index, default_value, true, false)!
	return int(number)
}

fn (mut runtime Runtime) string_repeat_value_count(values []Value) !int {
	number := runtime.string_value_offset(values, 0, 0.0, false, false)!
	if number < 0 {
		return -1
	}
	if !is_finite_number(number) {
		return error('string length must be finite')
	}
	return int(number)
}

fn (mut runtime Runtime) string_value_integer(values []Value, index int, default_value f64) !int {
	number := runtime.string_value_offset(values, index, default_value, false, false)!
	if !is_finite_number(number) {
		return error('string length must be finite')
	}
	return int(number)
}

fn (mut runtime Runtime) string_value_offset(values []Value, index int, default_value f64, undefined_uses_default bool, nan_uses_default bool) !f64 {
	if values.len <= index {
		return default_value
	}
	return runtime.string_to_integer_or_default(values[index], default_value,
		undefined_uses_default, nan_uses_default)
}

fn (mut runtime Runtime) string_value_arg(values []Value, index int, default_value string) !string {
	if values.len <= index {
		return default_value
	}
	return runtime.to_js_string_value(values[index])
}

fn (mut runtime Runtime) string_value_pad_filler(values []Value) !string {
	if values.len < 2 {
		return ' '
	}
	if values[1].kind == .undefined {
		return ' '
	}
	return runtime.to_js_string_value(values[1])
}
