module veloscript_core

fn builtin_bigint_object() Value {
	return global_native_function('BigInt').with_hidden_static_methods({
		'asIntN':  static_native_function('BigInt', 'asIntN')
		'asUintN': static_native_function('BigInt', 'asUintN')
	})
}

fn bigint_constructor_value(value Value) !Value {
	if value.kind == .bigint {
		return value
	}
	if value.kind == .number {
		if !is_integer_number(value.number) {
			return error('BigInt number must be an integer')
		}
		return bigint_value(i64(value.number).str())
	}
	if value.kind == .str {
		clean := value.text.trim_space()
		if clean == '' || !is_bigint_text(clean) {
			return error('invalid BigInt literal')
		}
		return bigint_value(normalize_bigint_text(clean))
	}
	if value.kind == .boolean {
		return bigint_value(if value.boolean { '1' } else { '0' })
	}
	return error('cannot convert value to BigInt')
}

fn is_bigint_text(text string) bool {
	mut index := 0
	if text[index] == `+` || text[index] == `-` {
		index++
	}
	if index >= text.len {
		return false
	}
	for index < text.len {
		if text[index] < `0` || text[index] > `9` {
			return false
		}
		index++
	}
	return true
}

fn normalize_bigint_text(text string) string {
	mut clean := text
	mut sign := ''
	if clean.starts_with('+') {
		clean = clean[1..]
	} else if clean.starts_with('-') {
		sign = '-'
		clean = clean[1..]
	}
	for clean.len > 1 && clean.starts_with('0') {
		clean = clean[1..]
	}
	if clean == '0' {
		return '0'
	}
	return sign + clean
}

fn call_bigint_static_values(name string, values []Value) !Value {
	return match name {
		'asIntN' { bigint_as_int_n(values) }
		'asUintN' { bigint_as_uint_n(values) }
		else { error('unsupported BigInt.${name}') }
	}
}

fn (mut runtime Runtime) call_bigint_member(name string, base Value, args []Expr) !Value {
	return match name {
		'toString' { string_value(bigint_to_radix_text(base, runtime.bigint_radix_arg(args)!)) }
		'valueOf' { base }
		else { error('unsupported BigInt.prototype.${name}') }
	}
}

fn (mut runtime Runtime) bigint_radix_arg(args []Expr) !int {
	if args.len == 0 {
		return 10
	}
	value := runtime.eval_expr(args[0])!
	if value.kind == .undefined {
		return 10
	}
	radix := int(to_number(value))
	if radix < 2 || radix > 36 {
		return error('BigInt.prototype.toString radix out of range')
	}
	return radix
}

fn bigint_to_radix_text(value Value, radix int) string {
	raw := to_bigint_i64(value) or { return value.display() }
	if radix == 10 {
		return raw.str()
	}
	mut n := raw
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

fn bigint_as_uint_n(values []Value) !Value {
	bits := if values.len > 0 { int(to_number(values[0])) } else { 0 }
	value := if values.len > 1 { to_bigint_i64(values[1])! } else { i64(0) }
	return bigint_value(uint_n(bits, value).str())
}

fn bigint_as_int_n(values []Value) !Value {
	bits := if values.len > 0 { int(to_number(values[0])) } else { 0 }
	unsigned := uint_n(bits, if values.len > 1 { to_bigint_i64(values[1])! } else { i64(0) })
	if bits <= 0 {
		return bigint_value('0')
	}
	if bits >= 63 {
		return bigint_value(unsigned.str())
	}
	limit := i64(u64(1) << (bits - 1))
	modulus := i64(u64(1) << bits)
	if unsigned >= limit {
		return bigint_value((unsigned - modulus).str())
	}
	return bigint_value(unsigned.str())
}

fn uint_n(bits int, value i64) i64 {
	if bits <= 0 {
		return 0
	}
	if bits >= 63 {
		return value
	}
	modulus := i64(u64(1) << bits)
	mut result := value % modulus
	if result < 0 {
		result += modulus
	}
	return result
}

fn bigint_binary_values(left Value, right Value, op string) !Value {
	if left.kind != .bigint || right.kind != .bigint {
		return error('cannot mix BigInt with non-BigInt')
	}
	left_int := to_bigint_i64(left)!
	right_int := to_bigint_i64(right)!
	return match op {
		'+' {
			bigint_value((left_int + right_int).str())
		}
		'-' {
			bigint_value((left_int - right_int).str())
		}
		'*' {
			bigint_value((left_int * right_int).str())
		}
		'**' {
			if right_int < 0 {
				error('BigInt exponent must be non-negative')
			} else {
				bigint_value(pow_bigint_i64(left_int, right_int).str())
			}
		}
		'/' {
			if right_int == 0 {
				error('BigInt division by zero')
			} else {
				bigint_value((left_int / right_int).str())
			}
		}
		'%' {
			if right_int == 0 {
				error('BigInt division by zero')
			} else {
				bigint_value((left_int % right_int).str())
			}
		}
		else {
			error('unsupported BigInt operator ${op}')
		}
	}
}

fn pow_bigint_i64(base i64, exponent i64) i64 {
	mut result := i64(1)
	mut factor := base
	mut remaining := exponent
	for remaining > 0 {
		if (remaining & 1) == 1 {
			result *= factor
		}
		factor *= factor
		remaining /= 2
	}
	return result
}

fn to_bigint_i64(value Value) !i64 {
	if value.kind == .bigint {
		return value.text.i64()
	}
	return to_bigint_i64(bigint_constructor_value(value)!)
}
