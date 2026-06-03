module veloscript_core

import strings

fn builtin_bigint_object() Value {
	return global_native_function('BigInt')
}

fn bigint_constructor_is_lazy(value Value) bool {
	return value.kind == .native_func && value.text == 'Global.BigInt'
}

fn bigint_constructor_static_property_value(key string) Value {
	return match key {
		'asIntN' { static_native_function('BigInt', 'asIntN') }
		'asUintN' { static_native_function('BigInt', 'asUintN') }
		'prototype' { builtin_bigint_prototype_reference() }
		else { undefined_value() }
	}
}

fn bigint_constructor_static_has_property(key string) bool {
	return bigint_constructor_static_property_name(key)
}

fn bigint_constructor_static_property_name(key string) bool {
	return match key {
		'asIntN', 'asUintN', 'prototype' { true }
		else { false }
	}
}

fn bigint_constructor_static_property_names() []string {
	return ['asIntN', 'asUintN', 'prototype']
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
		if clean == '' {
			return bigint_value('0')
		}
		return bigint_value(bigint_literal_text(clean)!)
	}
	if value.kind == .boolean {
		return bigint_value(if value.boolean { '1' } else { '0' })
	}
	return error('cannot convert value to BigInt')
}

fn (mut runtime Runtime) bigint_constructor_value_js(value Value) !Value {
	primitive := runtime.to_primitive_value(value, 'number')!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.bigint_from_primitive_for_constructor(primitive)
}

fn (mut runtime Runtime) bigint_from_primitive_for_constructor(value Value) Value {
	if value.kind == .bigint {
		return value
	}
	if value.kind == .number {
		if !is_integer_number(value.number) {
			return runtime.throw_js_error('RangeError', 'BigInt number must be an integer')
		}
		return bigint_value(i64(value.number).str())
	}
	if value.kind == .str {
		clean := value.text.trim_space()
		if clean == '' {
			return bigint_value('0')
		}
		text := bigint_literal_text(clean) or { return runtime.throw_syntax_error(err.msg()) }
		return bigint_value(text)
	}
	if value.kind == .boolean {
		return bigint_value(if value.boolean { '1' } else { '0' })
	}
	return runtime.throw_type_error('cannot convert value to BigInt')
}

fn (mut runtime Runtime) to_bigint_value(value Value) !Value {
	primitive := runtime.to_primitive_value(value, 'number')!
	if runtime.throwing {
		return undefined_value()
	}
	if primitive.kind == .bigint {
		return primitive
	}
	if primitive.kind == .boolean {
		return bigint_value(if primitive.boolean { '1' } else { '0' })
	}
	if primitive.kind == .str {
		clean := primitive.text.trim_space()
		if clean == '' {
			return bigint_value('0')
		}
		text := bigint_literal_text(clean) or {
			runtime.throw_syntax_error(err.msg())
			return undefined_value()
		}
		return bigint_value(text)
	}
	runtime.throw_type_error('cannot convert value to BigInt')
	return undefined_value()
}

fn bigint_literal_text(text string) !string {
	if has_bigint_base_prefix(text) {
		return parse_prefixed_bigint_text(text)!
	}
	if !is_bigint_text(text) {
		return error('invalid BigInt literal')
	}
	return normalize_bigint_text(text)
}

fn has_bigint_base_prefix(text string) bool {
	return text.len >= 2 && text[0] == `0` && (text[1] == `x` || text[1] == `X`
		|| text[1] == `b` || text[1] == `B` || text[1] == `o` || text[1] == `O`)
}

fn parse_prefixed_bigint_text(text string) !string {
	if text.len < 3 {
		return error('invalid BigInt literal')
	}
	radix := match text[1] {
		`x`, `X` { 16 }
		`b`, `B` { 2 }
		`o`, `O` { 8 }
		else { return error('invalid BigInt literal') }
	}

	mut value := '0'
	for index := 2; index < text.len; index++ {
		digit := bigint_digit_value(text[index])
		if digit < 0 || digit >= radix {
			return error('invalid BigInt literal')
		}
		value = bigint_decimal_mul_add(value, radix, digit)
	}
	return value
}

fn bigint_decimal_mul_add(text string, radix int, digit int) string {
	mut carry := digit
	mut out := []u8{len: text.len}
	for pos := text.len; pos > 0; pos-- {
		index := pos - 1
		next := int(text[index] - `0`) * radix + carry
		out[index] = u8(next % 10 + 48)
		carry = next / 10
	}
	mut prefix := []u8{}
	for carry > 0 {
		prefix << u8(carry % 10 + 48)
		carry /= 10
	}
	mut result := bigint_decimal_mul_add_text(prefix, out)
	for result.len > 1 && result.starts_with('0') {
		result = result[1..]
	}
	return result
}

fn bigint_decimal_mul_add_text(prefix []u8, digits []u8) string {
	if prefix.len == 0 {
		return digits.bytestr()
	}
	mut out := strings.new_builder(prefix.len + digits.len)
	for index := prefix.len; index > 0; index-- {
		out.write_u8(prefix[index - 1])
	}
	out.write_string(digits.bytestr())
	return out.str()
}

fn bigint_digit_value(ch u8) int {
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

fn (mut runtime Runtime) call_bigint_static_values(name string, values []Value) !Value {
	return match name {
		'asIntN' { runtime.bigint_as_int_n(values) }
		'asUintN' { runtime.bigint_as_uint_n(values) }
		else { error('unsupported BigInt.${name}') }
	}
}

fn (mut runtime Runtime) call_bigint_member(name string, base Value, args []Expr) !Value {
	return match name {
		'toString' {
			radix := runtime.bigint_radix_arg(args)!
			if runtime.throwing {
				return undefined_value()
			}
			string_value(bigint_to_radix_text(base, radix))
		}
		'toLocaleString' {
			string_value(bigint_to_radix_text(base, 10))
		}
		'valueOf' {
			base
		}
		else {
			error('unsupported BigInt.prototype.${name}')
		}
	}
}

fn builtin_bigint_prototype_object() Value {
	return builtin_object_with_identity({}, {
		'constructor':    global_native_function('BigInt')
		'toLocaleString': bigint_prototype_native_function('toLocaleString', 0)
		'toString':       bigint_prototype_native_function('toString', 1)
		'valueOf':        bigint_prototype_native_function('valueOf', 0)
	}, 'BigInt', 'BigInt.prototype')
}

fn builtin_bigint_prototype_reference() Value {
	return Value{
		kind:   .object
		text:   'BigInt'
		hidden: {
			object_identity_key: string_value('object:BigInt.prototype')
		}
	}
}

fn bigint_prototype_is_reference(value Value) bool {
	if value.kind != .object || value.text != 'BigInt' {
		return false
	}
	identity := object_identity(value) or { return false }
	return identity == 'object:BigInt.prototype'
}

fn bigint_prototype_reference_property_value(value Value, key string) Value {
	if !bigint_prototype_is_reference(value) || lazy_own_property_deleted(value, key) {
		return undefined_value()
	}
	return match key {
		'constructor' { global_native_function('BigInt') }
		else { bigint_prototype_member_value(key) }
	}
}

fn bigint_prototype_reference_has_property(value Value, key string) bool {
	return bigint_prototype_reference_property_value(value, key).kind != .undefined
}

fn bigint_prototype_method_names() []string {
	return ['constructor', 'toLocaleString', 'toString', 'valueOf']
}

fn bigint_prototype_member_value(name string) Value {
	return match name {
		'toLocaleString' { bigint_prototype_native_function('toLocaleString', 0) }
		'toString' { bigint_prototype_native_function('toString', 1) }
		'valueOf' { bigint_prototype_native_function('valueOf', 0) }
		else { undefined_value() }
	}
}

fn bigint_prototype_native_function(name string, length int) Value {
	return function_with_metadata(native_function_value('BigInt.prototype.${name}', 0), name,
		length)
}

fn is_bigint_prototype_native(name string) bool {
	return name.starts_with('BigInt.prototype.')
}

fn (mut runtime Runtime) call_bigint_prototype_native_values(name string, receiver Value, values []Value) !Value {
	bigint := bigint_this_value(receiver) or {
		return runtime.throw_type_error('BigInt.prototype.${name} receiver is not BigInt')
	}
	return match name {
		'toLocaleString' {
			string_value(bigint_to_radix_text(bigint, 10))
		}
		'toString' {
			radix := runtime.bigint_radix_values(values)!
			if runtime.throwing {
				return undefined_value()
			}
			string_value(bigint_to_radix_text(bigint, radix))
		}
		'valueOf' {
			bigint
		}
		else {
			error('unsupported BigInt.prototype.${name}')
		}
	}
}

fn bigint_this_value(receiver Value) ?Value {
	if receiver.kind == .bigint {
		return receiver
	}
	if receiver.kind == .object && receiver.text == 'BigInt' {
		value := object_property_lookup(receiver, 'value')
		if value.kind == .bigint {
			return value
		}
	}
	return none
}

fn (mut runtime Runtime) bigint_radix_values(values []Value) !int {
	if values.len == 0 || values[0].kind == .undefined {
		return 10
	}
	number := runtime.to_number_value(values[0])!
	if runtime.throwing {
		return 10
	}
	radix := int(number)
	if radix < 2 || radix > 36 {
		return error('BigInt.prototype.toString radix out of range')
	}
	return radix
}

fn (mut runtime Runtime) bigint_radix_arg(args []Expr) !int {
	if args.len == 0 {
		return 10
	}
	value := runtime.eval_expr(args[0])!
	if value.kind == .undefined {
		return 10
	}
	number := runtime.to_number_value(value)!
	if runtime.throwing {
		return 10
	}
	radix := int(number)
	if radix < 2 || radix > 36 {
		return error('BigInt.prototype.toString radix out of range')
	}
	return radix
}

fn bigint_to_radix_text(value Value, radix int) string {
	if radix == 10 {
		if value.kind == .bigint {
			return normalize_bigint_text(value.text)
		}
		return bigint_constructor_value(value) or { return value.display() }.text
	}
	bigint := bigint_constructor_value(value) or { return value.display() }
	parts := bigint_decimal_parts(bigint.text)
	if parts.digits == '0' {
		return '0'
	}
	digits := '0123456789abcdefghijklmnopqrstuvwxyz'
	mut remaining := parts.digits
	mut reversed := []u8{cap: parts.digits.len}
	for remaining != '0' {
		quotient, remainder := bigint_decimal_div_mod_text(remaining, radix.str()) or {
			return value.display()
		}
		digit := remainder.int()
		reversed << digits[digit]
		remaining = bigint_decimal_strip_leading_zeros(quotient)
	}
	mut out := strings.new_builder(reversed.len + if parts.negative { 1 } else { 0 })
	if parts.negative {
		out.write_u8(`-`)
	}
	for index := reversed.len; index > 0; index-- {
		out.write_u8(reversed[index - 1])
	}
	return out.str()
}

fn (mut runtime Runtime) bigint_as_uint_n(values []Value) !Value {
	bits := runtime.bigint_static_bits_value(values)!
	if runtime.throwing {
		return undefined_value()
	}
	value := runtime.bigint_static_i64_value(values)!
	if runtime.throwing {
		return undefined_value()
	}
	return bigint_value(uint_n(bits, value).str())
}

fn (mut runtime Runtime) bigint_as_int_n(values []Value) !Value {
	bits := runtime.bigint_static_bits_value(values)!
	if runtime.throwing {
		return undefined_value()
	}
	value := runtime.bigint_static_i64_value(values)!
	if runtime.throwing {
		return undefined_value()
	}
	unsigned := uint_n(bits, value)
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

fn (mut runtime Runtime) bigint_static_bits_value(values []Value) !int {
	value := if values.len > 0 { values[0] } else { undefined_value() }
	bits := runtime.to_index_value(value, 'BigInt bits')!
	if runtime.throwing {
		return 0
	}
	return bits
}

fn (mut runtime Runtime) bigint_static_i64_value(values []Value) !i64 {
	value := if values.len > 1 { values[1] } else { undefined_value() }
	bigint := runtime.to_bigint_value(value)!
	if runtime.throwing {
		return 0
	}
	return to_bigint_i64(bigint)!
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
	return match op {
		'+' {
			bigint_value(bigint_decimal_add_text(left.text, right.text))
		}
		'-' {
			bigint_value(bigint_decimal_sub_text(left.text, right.text))
		}
		'*' {
			bigint_value(bigint_decimal_mul_text(left.text, right.text))
		}
		'**' {
			right_int := to_bigint_i64(right)!
			if right_int < 0 {
				error('BigInt exponent must be non-negative')
			} else {
				bigint_value(bigint_decimal_pow_text(left.text, right_int)!)
			}
		}
		'/' {
			quotient, _ := bigint_decimal_div_mod_text(left.text, right.text)!
			bigint_value(quotient)
		}
		'%' {
			_, remainder := bigint_decimal_div_mod_text(left.text, right.text)!
			bigint_value(remainder)
		}
		else {
			error('unsupported BigInt operator ${op}')
		}
	}
}

fn to_bigint_i64(value Value) !i64 {
	if value.kind == .bigint {
		return value.text.i64()
	}
	return to_bigint_i64(bigint_constructor_value(value)!)
}
