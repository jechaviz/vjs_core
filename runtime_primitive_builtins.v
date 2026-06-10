module veloscript_core

import math
import strconv

const unspecified_exponential_digits = -101

struct NumberPrecisionArg {
	specified bool
	value     int
}

fn (mut runtime Runtime) call_number_member(name string, base Value, args []Expr) !Value {
	return match name {
		'toString' {
			radix := runtime.number_radix_arg(args) or {
				return runtime.throw_js_error('RangeError', err.msg())
			}
			if runtime.throwing {
				return undefined_value()
			}
			string_value(number_to_radix_text(base, radix))
		}
		'toLocaleString' {
			string_value(number_to_radix_text(base, 10))
		}
		'valueOf' {
			base
		}
		'toFixed' {
			digits := runtime.number_format_digits(args, 0)!
			if runtime.throwing {
				return undefined_value()
			}
			text := number_to_fixed_text(base, digits) or {
				return runtime.throw_js_error('RangeError', err.msg())
			}
			string_value(text)
		}
		'toExponential' {
			digits := runtime.number_format_digits(args, unspecified_exponential_digits)!
			if runtime.throwing {
				return undefined_value()
			}
			text := number_to_exponential_text(base, digits) or {
				return runtime.throw_js_error('RangeError', err.msg())
			}
			string_value(text)
		}
		'toPrecision' {
			precision := runtime.number_precision_arg(args)!
			if runtime.throwing {
				return undefined_value()
			}
			if !precision.specified {
				string_value(base.display())
			} else {
				text := number_to_precision_text(base, precision.value) or {
					return runtime.throw_js_error('RangeError', err.msg())
				}
				string_value(text)
			}
		}
		else {
			error('unsupported Number.prototype.${name}')
		}
	}
}

fn (mut runtime Runtime) call_boolean_member(name string, base Value, _ []Expr) !Value {
	return match name {
		'toString' {
			string_value(base.display())
		}
		'valueOf' {
			base
		}
		else {
			error('unsupported Boolean.prototype.${name}')
		}
	}
}

fn (mut runtime Runtime) call_number_prototype_native_values(name string, receiver Value, values []Value) !Value {
	number := runtime.number_prototype_receiver_value(receiver, name)!
	return match name {
		'toString' {
			radix := runtime.number_radix_value(values) or {
				return runtime.throw_js_error('RangeError', err.msg())
			}
			if runtime.throwing {
				return undefined_value()
			}
			string_value(number_to_radix_text(number, radix))
		}
		'toLocaleString' {
			string_value(number_to_radix_text(number, 10))
		}
		'valueOf' {
			number
		}
		'toFixed' {
			digits := runtime.number_format_digits_value(values, 0)!
			if runtime.throwing {
				return undefined_value()
			}
			text := number_to_fixed_text(number, digits) or {
				return runtime.throw_js_error('RangeError', err.msg())
			}
			string_value(text)
		}
		'toExponential' {
			digits := runtime.number_format_digits_value(values, unspecified_exponential_digits)!
			if runtime.throwing {
				return undefined_value()
			}
			text := number_to_exponential_text(number, digits) or {
				return runtime.throw_js_error('RangeError', err.msg())
			}
			string_value(text)
		}
		'toPrecision' {
			precision := runtime.number_precision_value(values)!
			if runtime.throwing {
				return undefined_value()
			}
			if !precision.specified {
				string_value(number.display())
			} else {
				text := number_to_precision_text(number, precision.value) or {
					return runtime.throw_js_error('RangeError', err.msg())
				}
				string_value(text)
			}
		}
		else {
			error('unsupported Number.prototype.${name}')
		}
	}
}

fn (mut runtime Runtime) call_boolean_prototype_native_values(name string, receiver Value, _ []Value) !Value {
	value := runtime.boolean_prototype_receiver_value(receiver, name)!
	return match name {
		'toString' { string_value(value.display()) }
		'valueOf' { value }
		else { error('unsupported Boolean.prototype.${name}') }
	}
}

fn (mut runtime Runtime) number_prototype_receiver_value(receiver Value, name string) !Value {
	if receiver.kind == .number {
		return receiver
	}
	if receiver.kind == .object && receiver.text == 'Number' {
		value := primitive_wrapper_inner_value(receiver)
		if value.kind == .number {
			return value
		}
	}
	return runtime.throw_type_error('Number.prototype.${name} receiver is not a Number')
}

fn (mut runtime Runtime) boolean_prototype_receiver_value(receiver Value, name string) !Value {
	if receiver.kind == .boolean {
		return receiver
	}
	if boolean_prototype_is_reference(receiver) {
		return bool_value(false)
	}
	if receiver.kind == .object && receiver.text == 'Boolean' {
		value := primitive_wrapper_inner_value(receiver)
		if value.kind == .boolean {
			return value
		}
	}
	return runtime.throw_type_error('Boolean.prototype.${name} receiver is not a Boolean')
}

fn (mut runtime Runtime) number_radix_value(values []Value) !int {
	if values.len == 0 || values[0].kind == .undefined {
		return 10
	}
	return runtime.number_radix_from_value(values[0])
}

fn (mut runtime Runtime) number_format_digits_value(values []Value, default_value int) !int {
	if values.len == 0 || values[0].kind == .undefined {
		return default_value
	}
	return runtime.number_integer_from_value(values[0], default_value)
}

fn (mut runtime Runtime) number_precision_value(values []Value) !NumberPrecisionArg {
	if values.len == 0 || values[0].kind == .undefined {
		return NumberPrecisionArg{}
	}
	return NumberPrecisionArg{
		specified: true
		value:     runtime.number_integer_from_value(values[0], 0)!
	}
}

fn number_to_radix_text(value Value, radix int) string {
	if radix == 10 || !is_integer_number(value.number) {
		return value.display()
	}
	mut n := i64(value.number)
	if n == 0 {
		return '0'
	}
	negative := n < 0
	if negative {
		n = -n
	}
	digits := '0123456789abcdefghijklmnopqrstuvwxyz'
	mut out := ''
	for n > 0 {
		digit := int(n % i64(radix))
		out = digits[digit].ascii_str() + out
		n /= i64(radix)
	}
	if negative {
		return '-' + out
	}
	return out
}

fn (mut runtime Runtime) number_radix_arg(args []Expr) !int {
	if args.len == 0 {
		return 10
	}
	value := runtime.eval_expr(args[0])!
	if value.kind == .undefined {
		return 10
	}
	return runtime.number_radix_from_value(value)
}

fn (mut runtime Runtime) number_radix_from_value(value Value) !int {
	number := runtime.to_number_value(value)!
	if runtime.throwing {
		return 10
	}
	radix := number_to_integer_or_infinity_int(number)
	if radix < 2 || radix > 36 {
		return error('Number.prototype.toString radix out of range')
	}
	return radix
}

fn (mut runtime Runtime) number_format_digits(args []Expr, default_value int) !int {
	if args.len == 0 {
		return default_value
	}
	value := runtime.eval_expr(args[0])!
	if value.kind == .undefined {
		return default_value
	}
	return runtime.number_integer_from_value(value, default_value)
}

fn (mut runtime Runtime) number_precision_arg(args []Expr) !NumberPrecisionArg {
	if args.len == 0 {
		return NumberPrecisionArg{}
	}
	value := runtime.eval_expr(args[0])!
	if value.kind == .undefined {
		return NumberPrecisionArg{}
	}
	return NumberPrecisionArg{
		specified: true
		value:     runtime.number_integer_from_value(value, 0)!
	}
}

fn (mut runtime Runtime) number_integer_from_value(value Value, default_value int) !int {
	number := runtime.to_number_value(value)!
	if runtime.throwing {
		return default_value
	}
	return number_to_integer_or_infinity_int(number)
}

fn number_to_integer_or_infinity_int(number f64) int {
	if is_nan_number(number) || number == 0 {
		return 0
	}
	if !is_finite_number(number) {
		return if number < 0 { -2147483648 } else { 2147483647 }
	}
	if number > 2147483647.0 {
		return 2147483647
	}
	if number < -2147483648.0 {
		return -2147483648
	}
	return int(math.trunc(number))
}

fn number_to_fixed_text(value Value, digits int) !string {
	if digits < 0 || digits > 100 {
		return error('Number.prototype.toFixed digits out of range')
	}
	if !is_finite_number(value.number) || abs_number(value.number) >= 1.0e21 {
		return value.display()
	}
	return number_to_fixed_decimal_text(value.number, digits)
}

fn number_to_exponential_text(value Value, digits int) !string {
	if !is_finite_number(value.number) {
		return value.display()
	}
	if digits != unspecified_exponential_digits && (digits < 0 || digits > 100) {
		return error('Number.prototype.toExponential digits out of range')
	}
	if value.number == 0 {
		return zero_exponential_text(digits)
	}
	text := if digits == unspecified_exponential_digits {
		strconv.ftoa_64(value.number)
	} else {
		number_to_exponential_decimal_text(value.number, digits)
	}
	return normalize_js_exponent(text)
}

fn number_to_precision_text(value Value, precision int) !string {
	if !is_finite_number(value.number) {
		return value.display()
	}
	if precision < 1 || precision > 100 {
		return error('Number.prototype.toPrecision precision out of range')
	}
	if value.number == 0 {
		return number_to_fixed_text(value, precision - 1)!
	}
	exponent := number_decimal_exponent(abs_number(value.number))
	if exponent < -6 || exponent >= precision {
		return number_to_exponential_text(value, precision - 1)!
	}
	fraction_digits := precision - exponent - 1
	return number_to_fixed_text(value, if fraction_digits > 0 { fraction_digits } else { 0 })!
}

fn zero_exponential_text(digits int) string {
	if digits <= 0 {
		return '0e+0'
	}
	return '0.' + '0'.repeat(digits) + 'e+0'
}

fn number_to_exponential_decimal_text(number f64, digits int) string {
	sign := if number < 0 { '-' } else { '' }
	absolute := abs_number(number)
	mut exponent := number_decimal_exponent(absolute)
	mut scaled := number_scaled_decimal_integer_text(absolute, digits - exponent)
	expected_len := digits + 1
	if scaled.len > expected_len {
		exponent += scaled.len - expected_len
		scaled = scaled[..expected_len]
	}
	if scaled.len < expected_len {
		scaled = '0'.repeat(expected_len - scaled.len) + scaled
	}
	mantissa := if digits == 0 { scaled[..1] } else { scaled[..1] + '.' + scaled[1..] }
	exponent_sign := if exponent < 0 { '-' } else { '+' }
	exponent_text := if exponent < 0 { (-exponent).str() } else { exponent.str() }
	return sign + mantissa + 'e' + exponent_sign + exponent_text
}

fn number_decimal_exponent(absolute f64) int {
	mut exponent := int(math.floor(math.log10(absolute)))
	for absolute < math.pow(10, exponent) {
		exponent--
	}
	for absolute >= math.pow(10, exponent + 1) {
		exponent++
	}
	return exponent
}

fn normalize_js_exponent(text string) string {
	index := text.last_index('e') or { return text }
	if index + 2 >= text.len {
		return text
	}
	mantissa := text[..index]
	sign := text[index + 1].ascii_str()
	mut digits := text[index + 2..]
	for digits.len > 1 && digits[0] == `0` {
		digits = digits[1..]
	}
	if digits == '' {
		digits = '0'
	}
	return mantissa + 'e' + sign + digits
}
