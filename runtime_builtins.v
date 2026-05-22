module veloscript_core

import math

fn (mut runtime Runtime) call_object_static(name string, args []Expr) !Value {
	match name {
		'assign' {
			return runtime.object_assign(args)
		}
		'keys' {
			if args.len == 0 {
				return error('Object.keys requires an argument')
			}
			base := runtime.eval_expr(args[0])!
			if base.kind == .proxy {
				return runtime.proxy_object_keys(base)!
			}
			return object_keys(base)!
		}
		'values' {
			if args.len == 0 {
				return error('Object.values requires an argument')
			}
			return object_values(runtime.eval_expr(args[0])!)!
		}
		'entries' {
			if args.len == 0 {
				return error('Object.entries requires an argument')
			}
			return object_entries(runtime.eval_expr(args[0])!)!
		}
		'groupBy' {
			return runtime.object_group_by(args)
		}
		'is', 'fromEntries', 'isFrozen', 'isSealed', 'isExtensible', 'getOwnPropertyDescriptors',
		'getOwnPropertySymbols' {
			return call_object_static_values(name, runtime.eval_argument_values(args)!)
		}
		'freeze' {
			return runtime.object_freeze(args)
		}
		'seal' {
			return runtime.object_seal(args)
		}
		'preventExtensions' {
			return runtime.object_prevent_extensions(args)
		}
		'hasOwn' {
			return runtime.object_has_own_static(args)
		}
		'getOwnPropertyDescriptor' {
			return runtime.object_get_own_property_descriptor(args)
		}
		'getOwnPropertyNames' {
			return runtime.object_get_own_property_names(args)
		}
		'defineProperty' {
			return runtime.object_define_property(args)
		}
		'defineProperties' {
			return runtime.object_define_properties(args)
		}
		'create' {
			return runtime.object_create(args)
		}
		'getPrototypeOf' {
			return runtime.object_get_prototype_of(args)
		}
		'setPrototypeOf' {
			return runtime.object_set_prototype_of(args)
		}
		else {
			return error('unsupported Object.${name}')
		}
	}
}

fn call_object_static_values(name string, values []Value) !Value {
	return match name {
		'assign' { object_assign_values(values) }
		'keys' { object_keys(first_object_static_arg(values, 'Object.keys')!) }
		'values' { object_values(first_object_static_arg(values, 'Object.values')!) }
		'entries' { object_entries(first_object_static_arg(values, 'Object.entries')!) }
		'is' { object_is_values(values) }
		'fromEntries' { object_from_entries_values(values) }
		'hasOwn' { object_has_own_static_values(values) }
		'freeze' { object_freeze_values(values) }
		'seal' { object_seal_values(values) }
		'preventExtensions' { object_prevent_extensions_values(values) }
		'isFrozen' { object_is_frozen_values(values) }
		'isSealed' { object_is_sealed_values(values) }
		'isExtensible' { object_is_extensible_values(values) }
		'getOwnPropertyDescriptor' { object_get_own_property_descriptor_values(values) }
		'getOwnPropertyDescriptors' { object_get_own_property_descriptors_values(values) }
		'getOwnPropertyNames' { object_get_own_property_names_values(values) }
		'getOwnPropertySymbols' { object_get_own_property_symbols_values(values) }
		'defineProperty' { object_define_property_values(values) }
		'defineProperties' { object_define_properties_values(values) }
		'create' { object_create_values(values) }
		'getPrototypeOf' { object_get_prototype_of_values(values) }
		'setPrototypeOf' { object_set_prototype_of_values(values) }
		else { error('unsupported Object.${name}') }
	}
}

fn (mut runtime Runtime) object_assign(args []Expr) !Value {
	target := object_assign_values(runtime.eval_argument_values(args)!)!
	if args[0].kind == .identifier {
		runtime.assign_name(args[0].value, target)
	}
	return target
}

fn (mut runtime Runtime) call_object_member(name string, base Value, args []Expr) !Value {
	return runtime.call_object_prototype_member(name, base, args)
}

fn object_keys(base Value) !Value {
	mut items := []Value{}
	for key in object_key_names(base)! {
		items << string_value(key)
	}

	return array_value(items)
}

fn object_values(base Value) !Value {
	mut items := []Value{}
	for key in object_key_names(base)! {
		items << object_property_value(base, key)
	}
	return array_value(items)
}

fn object_entries(base Value) !Value {
	mut items := []Value{}
	for key in object_key_names(base)! {
		items << array_value([string_value(key), object_property_value(base, key)])
	}
	return array_value(items)
}

fn object_from_entries_values(values []Value) !Value {
	if values.len == 0 {
		return error('Object.fromEntries requires an argument')
	}
	mut fields := map[string]Value{}
	for entry in iterable_items(values[0])! {
		if entry.kind != .array || entry.items.len < 2 {
			return error('Object.fromEntries entry must be a pair')
		}
		fields[entry.items[0].display()] = entry.items[1]
	}
	return object_value(fields)
}

fn object_is_values(values []Value) Value {
	left := if values.len > 0 { values[0] } else { undefined_value() }
	right := if values.len > 1 { values[1] } else { undefined_value() }
	if left.kind != right.kind {
		return bool_value(false)
	}
	if left.kind == .number {
		if is_nan_number(left.number) && is_nan_number(right.number) {
			return bool_value(true)
		}
		return bool_value(math.f64_bits(left.number) == math.f64_bits(right.number))
	}
	return bool_value(left.display() == right.display())
}

fn object_key_names(base Value) ![]string {
	match base.kind {
		.object {
			return sorted_property_keys(string_property_keys(base.fields))
		}
		.func, .native_func {
			return sorted_property_keys(string_property_keys(base.fields))
		}
		.array {
			mut keys := []string{cap: base.items.len}
			for index in 0 .. base.items.len {
				keys << index.str()
			}
			for key in sorted_property_keys(string_property_keys(base.fields)) {
				if key !in keys {
					keys << key
				}
			}
			return keys
		}
		.proxy {
			return object_key_names(proxy_target(base))!
		}
		.str {
			mut keys := []string{cap: base.text.len}
			for index in 0 .. base.text.len {
				keys << index.str()
			}
			return keys
		}
		.set, .map {
			return []
		}
		else {
			return error('Object target is not object coercible')
		}
	}
}

fn string_property_keys(fields map[string]Value) []string {
	mut keys := []string{cap: fields.len}
	for key in fields.keys() {
		if !is_symbol_property_key(key) {
			keys << key
		}
	}
	return keys
}

fn sorted_property_keys(keys []string) []string {
	mut indexes := []string{}
	mut names := []string{}
	for key in keys {
		if is_array_index_property_key(key) {
			insert_array_index_key(mut indexes, key)
		} else {
			names << key
		}
	}
	names.sort()
	mut ordered := indexes.clone()
	ordered << names
	return ordered
}

fn insert_array_index_key(mut keys []string, key string) {
	mut index := 0
	for index < keys.len && keys[index].int() < key.int() {
		index++
	}
	keys.insert(index, key)
}

fn is_array_index_property_key(key string) bool {
	if key == '' || (key.len > 1 && key[0] == `0`) {
		return false
	}
	for ch in key {
		if ch < `0` || ch > `9` {
			return false
		}
	}
	index := key.int()
	return index >= 0 && index.str() == key
}

fn object_property_value(base Value, key string) Value {
	match base.kind {
		.object {
			return base.fields[key] or { base.hidden[key] or { undefined_value() } }
		}
		.func, .native_func {
			return base.fields[key] or { base.hidden[key] or { undefined_value() } }
		}
		.array {
			index := key.int()
			if index >= 0 && index < base.items.len {
				return base.items[index]
			}
			return base.fields[key] or { base.hidden[key] or { undefined_value() } }
		}
		.proxy {
			return object_property_value(proxy_target(base), key)
		}
		.str {
			index := key.int()
			if index >= 0 && index < base.text.len {
				return string_value(base.text[index].ascii_str())
			}
		}
		else {}
	}

	return undefined_value()
}

fn iteration_values(base Value, mode string) ![]Value {
	if mode == 'in' {
		return object_keys(base)!.items
	}
	if mode == 'of' {
		return iterable_items(base)!
	}
	return error('unsupported iteration mode ${mode}')
}

fn iterable_items(base Value) ![]Value {
	match base.kind {
		.array {
			return base.items.clone()
		}
		.set, .map {
			if base.text == 'WeakSet' || base.text == 'WeakMap' {
				return error('value is not iterable')
			}
			return base.items.clone()
		}
		.str {
			mut items := []Value{cap: base.text.len}
			for index in 0 .. base.text.len {
				items << string_value(base.text[index].ascii_str())
			}
			return items
		}
		else {
			return error('value is not iterable')
		}
	}
}

fn (mut runtime Runtime) call_math(name string, args []Expr) !Value {
	values := runtime.eval_argument_values(args)!
	return call_math_values(name, values)
}

fn call_math_values(name string, values []Value) !Value {
	return match name {
		'abs' { number_value(abs_number(math_arg(values, 0))) }
		'acos' { number_value(math.acos(math_arg(values, 0))) }
		'acosh' { number_value(math.acosh(math_arg(values, 0))) }
		'asin' { number_value(math.asin(math_arg(values, 0))) }
		'asinh' { number_value(math.asinh(math_arg(values, 0))) }
		'atan' { number_value(math.atan(math_arg(values, 0))) }
		'atan2' { number_value(math.atan2(math_arg(values, 0), math_arg(values, 1))) }
		'atanh' { number_value(math.atanh(math_arg(values, 0))) }
		'max' { number_value(max_math_args(values)) }
		'min' { number_value(min_math_args(values)) }
		'floor' { number_value(math.floor(math_arg(values, 0))) }
		'f16round' { number_value(math_f16round_value(math_arg(values, 0))) }
		'ceil' { number_value(math.ceil(math_arg(values, 0))) }
		'trunc' { number_value(math.trunc(math_arg(values, 0))) }
		'cos' { number_value(math.cos(math_arg(values, 0))) }
		'cosh' { number_value(math.cosh(math_arg(values, 0))) }
		'exp' { number_value(math.exp(math_arg(values, 0))) }
		'expm1' { number_value(math.expm1(math_arg(values, 0))) }
		'fround' { number_value(math_fround_value(math_arg(values, 0))) }
		'log' { number_value(math.log(math_arg(values, 0))) }
		'log1p' { number_value(math.log1p(math_arg(values, 0))) }
		'log2' { number_value(math.log2(math_arg(values, 0))) }
		'log10' { number_value(math.log10(math_arg(values, 0))) }
		'round' { number_value(round_js_number(math_arg(values, 0))) }
		'sign' { number_value(sign_js_number(math_arg(values, 0))) }
		'sin' { number_value(math.sin(math_arg(values, 0))) }
		'sinh' { number_value(math.sinh(math_arg(values, 0))) }
		'sqrt' { number_value(math.sqrt(math_arg(values, 0))) }
		'tan' { number_value(math.tan(math_arg(values, 0))) }
		'tanh' { number_value(math.tanh(math_arg(values, 0))) }
		'pow' { number_value(math.pow(math_arg(values, 0), math_arg(values, 1))) }
		'cbrt' { number_value(math.cbrt(math_arg(values, 0))) }
		'clz32' { number_value(math_clz32(values)) }
		'hypot' { number_value(math_hypot_values(values)) }
		'imul' { number_value(math_imul_values(values)) }
		else { error('unsupported Math.${name}') }
	}
}

fn has_own_property(base Value, key string) bool {
	match base.kind {
		.object {
			if _ := base.fields[key] {
				return true
			}
			_ := base.hidden[key] or { return false }
			return true
		}
		.func, .native_func {
			if _ := base.fields[key] {
				return true
			}
			_ := base.hidden[key] or { return false }
			return true
		}
		.array {
			if key == 'length' || array_index_exists(base, key) {
				return true
			}
			if _ := base.fields[key] {
				return true
			}
			_ := base.hidden[key] or { return false }
			return true
		}
		.proxy {
			return has_property(proxy_target(base), key)
		}
		.str {
			return key == 'length' || string_index_exists(base, key)
		}
		else {
			return false
		}
	}
}

fn array_index_exists(base Value, key string) bool {
	index := key.int()
	return index.str() == key && index >= 0 && index < base.items.len
}

fn string_index_exists(base Value, key string) bool {
	index := key.int()
	return index.str() == key && index >= 0 && index < base.text.len
}

fn clamp_index(value int, length int) int {
	if value < 0 {
		adjusted := length + value
		if adjusted < 0 {
			return 0
		}
		return adjusted
	}
	if value > length {
		return length
	}
	return value
}

fn abs_number(value f64) f64 {
	if value < 0 {
		return -value
	}
	return value
}

fn math_arg(values []Value, index int) f64 {
	if index >= values.len {
		return math.nan()
	}
	return to_number(values[index])
}

fn max_math_args(values []Value) f64 {
	if values.len == 0 {
		return math.inf(-1)
	}
	mut result := math_arg(values, 0)
	if is_nan_number(result) {
		return math.nan()
	}
	for index in 1 .. values.len {
		value := math_arg(values, index)
		if is_nan_number(value) {
			return math.nan()
		}
		if value > result
			|| (value == 0 && result == 0 && is_negative_zero_number(result)
			&& !is_negative_zero_number(value)) {
			result = value
		}
	}
	return result
}

fn min_math_args(values []Value) f64 {
	if values.len == 0 {
		return math.inf(1)
	}
	mut result := math_arg(values, 0)
	if is_nan_number(result) {
		return math.nan()
	}
	for index in 1 .. values.len {
		value := math_arg(values, index)
		if is_nan_number(value) {
			return math.nan()
		}
		if value < result
			|| (value == 0 && result == 0 && !is_negative_zero_number(result)
			&& is_negative_zero_number(value)) {
			result = value
		}
	}
	return result
}

fn round_js_number(value f64) f64 {
	if !is_finite_number(value) || value == 0 {
		return value
	}
	return math.floor(value + 0.5)
}

fn sign_js_number(value f64) f64 {
	if is_nan_number(value) || value == 0 {
		return value
	}
	if value < 0 {
		return -1.0
	}
	return 1.0
}

fn math_fround_value(value f64) f64 {
	return f64(f32(value))
}

fn is_negative_zero_number(value f64) bool {
	return value == 0 && math.f64_bits(value) == u64(0x8000000000000000)
}

fn math_clz32(values []Value) f64 {
	value := if values.len > 0 { to_uint32_value(values[0]) } else { u32(0) }
	return f64(clz32_u32(value))
}

fn clz32_u32(value u32) int {
	if value == 0 {
		return 32
	}
	mut count := 0
	mut shifted := value
	if (shifted & u32(0xffff0000)) == 0 {
		count += 16
		shifted <<= 16
	}
	if (shifted & u32(0xff000000)) == 0 {
		count += 8
		shifted <<= 8
	}
	if (shifted & u32(0xf0000000)) == 0 {
		count += 4
		shifted <<= 4
	}
	if (shifted & u32(0xc0000000)) == 0 {
		count += 2
		shifted <<= 2
	}
	if (shifted & u32(0x80000000)) == 0 {
		count++
	}
	return count
}

fn math_hypot_values(values []Value) f64 {
	if values.len == 0 {
		return 0.0
	}
	mut max_abs := 0.0
	mut scaled_sum := 0.0
	mut has_nan := false
	for value in values {
		number := to_number(value)
		if number == math.inf(1) || number == math.inf(-1) {
			return math.inf(1)
		}
		if is_nan_number(number) {
			has_nan = true
			continue
		}
		absolute := abs_number(number)
		if absolute == 0 {
			continue
		}
		if absolute > max_abs {
			ratio := max_abs / absolute
			scaled_sum = scaled_sum * ratio * ratio + 1.0
			max_abs = absolute
		} else {
			ratio := absolute / max_abs
			scaled_sum += ratio * ratio
		}
	}
	if has_nan {
		return math.nan()
	}
	if max_abs == 0 {
		return 0.0
	}
	return max_abs * math.sqrt(scaled_sum)
}

fn math_imul_values(values []Value) f64 {
	left := if values.len > 0 { to_uint32_value(values[0]) } else { u32(0) }
	right := if values.len > 1 { to_uint32_value(values[1]) } else { u32(0) }
	product := u32((u64(left) * u64(right)) & u64(0xffffffff))
	return f64(i32(product))
}
