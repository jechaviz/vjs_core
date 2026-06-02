module veloscript_core

const typed_array_constructor_names = ['Int8Array', 'Uint8Array', 'Int16Array', 'Uint16Array',
	'Int32Array', 'Uint32Array', 'Uint8ClampedArray', 'BigInt64Array', 'BigUint64Array',
	'Float16Array', 'Float32Array', 'Float64Array']
const typed_array_buffer_ref_key = '__veloscript_typed_array_buffer_ref__'
const typed_array_buffer_value_key = '__veloscript_typed_array_buffer_value__'
const typed_array_byte_offset_key = '__veloscript_typed_array_byte_offset__'

fn is_typed_array_constructor(name string) bool {
	return name in typed_array_constructor_names
}

fn is_typed_array_native(name string) bool {
	return name.starts_with('Global.') && is_typed_array_constructor(name.all_after('Global.'))
}

fn is_bigint_typed_array_constructor(name string) bool {
	return name == 'BigInt64Array' || name == 'BigUint64Array'
}

fn builtin_typed_array_constructor(name string) Value {
	mut hidden := typed_array_constructor_hidden(name)
	hidden['prototype'] = builtin_typed_array_prototype_reference(name)
	return typed_array_constructor_with_intrinsic_parent(name, hidden)
}

fn typed_array_constructor_hidden(name string) map[string]Value {
	mut hidden := map[string]Value{}
	for key, value in typed_array_constructor_static_hidden(name) {
		hidden[key] = value
	}
	return hidden
}

fn typed_array_constructor_static_hidden(_name string) map[string]Value {
	return {}
}

fn builtin_typed_array_constructor_reference(name string) Value {
	return typed_array_constructor_with_intrinsic_parent(name, typed_array_constructor_hidden(name))
}

fn typed_array_constructor_with_intrinsic_parent(name string, hidden map[string]Value) Value {
	return Value{
		kind:   .native_func
		text:   'Global.${name}'
		hidden: hidden.clone()
	}
}

fn builtin_typed_array_prototype_object(name string) Value {
	return builtin_object_with_prototype_identity({}, {
		'BYTES_PER_ELEMENT': number_value(typed_array_bytes(name))
		'constructor':       global_native_function(name)
	}, builtin_typed_array_intrinsic_prototype_reference(), '${name}.prototype',
		'${name}.prototype')
}

fn builtin_typed_array_prototype_reference(name string) Value {
	return typed_array_prototype_reference_cached(name)
}

fn builtin_typed_array_intrinsic_constructor() Value {
	return global_native_function('TypedArray').with_hidden_static_methods(typed_array_intrinsic_constructor_hidden(builtin_typed_array_intrinsic_prototype_reference()))
}

fn typed_array_value(name string, items []Value) Value {
	return typed_array_value_with_hidden(name, items, {})
}

fn typed_array_value_owned(name string, items []Value) Value {
	return typed_array_value_with_hidden_owned(name, items, {})
}

fn typed_array_value_with_hidden(name string, items []Value, hidden map[string]Value) Value {
	return Value{
		kind:         .array
		text:         name
		items:        items.clone()
		hidden:       hidden.clone()
		has_proto:    true
		proto_fields: map[string]Value{}
		proto_hidden: map[string]Value{}
	}
}

fn typed_array_value_with_hidden_owned(name string, items []Value, hidden map[string]Value) Value {
	return Value{
		kind:         .array
		text:         name
		items:        items
		hidden:       hidden.clone()
		has_proto:    true
		proto_fields: map[string]Value{}
		proto_hidden: map[string]Value{}
	}
}

fn is_typed_array_value(value Value) bool {
	return value.kind == .array && is_typed_array_constructor(value.text)
}

fn (mut runtime Runtime) new_typed_array(name string, args []Expr) !Value {
	values := runtime.eval_argument_values(args)!
	mut result := runtime.typed_array_constructor_values(name, values)!
	if runtime.throwing {
		return result
	}
	if args.len > 0 && args[0].kind == .identifier && values.len > 0
		&& is_array_buffer_value(values[0]) {
		byte_offset := typed_array_byte_offset_value(result)
		result = typed_array_with_buffer_ref(result, args[0].value, byte_offset)
	}
	return result
}

fn typed_array_constructor_values(name string, values []Value) !Value {
	if values.len == 0 {
		return typed_array_value(name, [])
	}
	if is_array_buffer_value(values[0]) {
		return typed_array_from_buffer(name, values)
	}
	if typed_array_constructor_uses_length_argument(values[0]) {
		return typed_array_with_length(name, typed_array_length_index(values[0])!)!
	}
	return typed_array_from_iterable(name, values[0])
}

fn (mut runtime Runtime) typed_array_constructor_values(name string, values []Value) !Value {
	if values.len > 0 && is_array_buffer_value(values[0]) {
		result := runtime.typed_array_from_buffer_values(name, values)!
		if runtime.throwing {
			return undefined_value()
		}
		runtime.guard_array_items(result.items.len, '${name} constructor')!
		return result
	}
	result := if values.len > 0 && typed_array_constructor_uses_length_argument(values[0]) {
		length := runtime.to_index_value(values[0], '${name} length')!
		if runtime.throwing {
			return undefined_value()
		}
		runtime.guard_array_items(length, '${name} constructor')!
		if runtime.throwing {
			return undefined_value()
		}
		typed_array_with_length(name, length)!
	} else if values.len > 0 && !is_array_buffer_value(values[0]) {
		runtime.typed_array_from_iterable_value(name, values[0])!
	} else {
		typed_array_constructor_values(name, values)!
	}
	runtime.guard_array_items(result.items.len, '${name} constructor')!
	return result
}

fn typed_array_constructor_uses_length_argument(value Value) bool {
	return value.kind !in [.object, .array, .set, .map, .promise, .proxy, .func, .native_func,
		.date, .regexp, .dom_node, .class_list]
}

fn typed_array_length_index(value Value) !int {
	if value.kind == .symbol {
		return error('Cannot convert a Symbol value to a number')
	}
	if value.kind == .bigint {
		return error('Cannot convert a BigInt value to a number')
	}
	number := to_number(value)
	if is_nan_number(number) || number == 0 {
		return 0
	}
	if !is_finite_number(number) {
		return error('TypedArray length out of range')
	}
	integer := int(number)
	if integer < 0 || number > js_max_safe_integer || number > max_host_index_integer {
		return error('TypedArray length out of range')
	}
	return integer
}

fn (mut runtime Runtime) typed_array_from_buffer_values(name string, values []Value) !Value {
	mut buffer := runtime.typed_array_checked_current_buffer(values[0])!
	if runtime.throwing {
		return undefined_value()
	}
	bytes_per_element := typed_array_bytes(name)
	byte_offset := if values.len > 1 {
		runtime.to_index_value(values[1], '${name} byteOffset')!
	} else {
		0
	}
	if runtime.throwing {
		return undefined_value()
	}
	buffer = runtime.typed_array_checked_current_buffer(values[0])!
	if runtime.throwing {
		return undefined_value()
	}
	if bytes_per_element > 0 && byte_offset % bytes_per_element != 0 {
		return runtime.throw_js_error('RangeError', '${name} byteOffset is not aligned')
	}
	if byte_offset > buffer.items.len {
		return runtime.throw_js_error('RangeError', '${name} byteOffset out of range')
	}
	length := if values.len > 2 && values[2].kind != .undefined {
		computed_length := runtime.to_index_value(values[2], '${name} length')!
		if runtime.throwing {
			return undefined_value()
		}
		buffer = runtime.typed_array_checked_current_buffer(values[0])!
		if runtime.throwing {
			return undefined_value()
		}
		computed_length
	} else if bytes_per_element <= 0 {
		0
	} else {
		remaining := buffer.items.len - byte_offset
		if remaining % bytes_per_element != 0 && !array_buffer_resizable(buffer) {
			return runtime.throw_js_error('RangeError', '${name} buffer length is not aligned')
		}
		remaining / bytes_per_element
	}
	if runtime.throwing {
		return undefined_value()
	}
	byte_length := length * bytes_per_element
	if byte_offset + byte_length > buffer.items.len {
		return runtime.throw_js_error('RangeError', '${name} length out of range')
	}
	items := typed_array_items_from_buffer(name, buffer, byte_offset, length)!
	mut result := typed_array_value(name, items)
	result = typed_array_with_buffer_value(result, buffer, byte_offset)
	if values.len > 2 && values[2].kind != .undefined {
		mut hidden := result.hidden.clone()
		hidden[typed_array_fixed_length_key] = bool_value(true)
		result = typed_array_value_with_hidden(name, result.items, hidden)
	}
	return result
}

fn (mut runtime Runtime) typed_array_checked_current_buffer(value Value) !Value {
	buffer := runtime.current_array_buffer_value(value)
	if runtime.array_buffer_is_detached(buffer) {
		return runtime.throw_type_error('ArrayBuffer is detached')
	}
	return buffer
}

fn typed_array_from_buffer(name string, values []Value) !Value {
	buffer := values[0]
	bytes_per_element := typed_array_bytes(name)
	byte_offset := if values.len > 1 { int(to_number(values[1])) } else { 0 }
	if byte_offset < 0 || byte_offset > buffer.items.len {
		return error('TypedArray byteOffset out of range')
	}
	length := if values.len > 2 && values[2].kind != .undefined {
		int(to_number(values[2]))
	} else if bytes_per_element <= 0 {
		0
	} else {
		(buffer.items.len - byte_offset) / bytes_per_element
	}
	items := typed_array_items_from_buffer(name, buffer, byte_offset, length)!
	mut result := typed_array_value(name, items)
	result = typed_array_with_buffer_value(result, buffer, byte_offset)
	if values.len > 2 && values[2].kind != .undefined {
		mut hidden := result.hidden.clone()
		hidden[typed_array_fixed_length_key] = bool_value(true)
		result = typed_array_value_with_hidden(name, result.items, hidden)
	}
	return result
}

fn typed_array_items_from_buffer(name string, buffer Value, byte_offset int, length int) ![]Value {
	bytes_per_element := typed_array_bytes(name)
	mut items := []Value{cap: length}
	for index in 0 .. length {
		byte_index := byte_offset + index * bytes_per_element
		if byte_index >= 0 && byte_index + bytes_per_element <= buffer.items.len {
			items << typed_array_element_from_buffer(name, buffer, byte_index)!
		} else {
			items << typed_array_zero_element(name)
		}
	}
	return items
}

fn typed_array_with_buffer_ref(value Value, buffer_name string, byte_offset int) Value {
	mut hidden := value.hidden.clone()
	hidden[typed_array_buffer_ref_key] = string_value(buffer_name)
	hidden[typed_array_byte_offset_key] = number_value(byte_offset)
	return typed_array_value_with_hidden(value.text, value.items, hidden)
}

fn typed_array_with_buffer_value(value Value, buffer Value, byte_offset int) Value {
	mut hidden := value.hidden.clone()
	hidden[typed_array_buffer_value_key] = buffer
	hidden[typed_array_byte_offset_key] = number_value(byte_offset)
	return typed_array_value_with_hidden(value.text, value.items, hidden)
}

fn typed_array_buffer_value(base Value) Value {
	bytes_per_element := typed_array_bytes(base.text)
	mut bytes := []Value{cap: base.items.len * bytes_per_element}
	for item in base.items {
		bytes << typed_array_element_bytes(base.text, item)
	}
	return array_buffer_value(bytes)
}

fn typed_array_with_length(name string, length int) !Value {
	mut items := []Value{cap: length}
	for _ in 0 .. length {
		items << typed_array_zero_element(name)
	}
	return typed_array_value_owned(name, items)
}

fn (mut runtime Runtime) sync_typed_array_buffer_ref(view Value) ! {
	buffer_ref := view.hidden[typed_array_buffer_ref_key] or { return }
	if buffer_ref.kind != .str {
		return
	}
	buffer := runtime.lookup(buffer_ref.text) or { return }
	if !is_array_buffer_value(buffer) {
		return
	}
	byte_offset_value := view.hidden[typed_array_byte_offset_key] or { number_value(0) }
	byte_offset := int(byte_offset_value.number)
	bytes_per_element := typed_array_bytes(view.text)
	mut bytes := buffer.items.clone()
	for index, item in view.items {
		byte_index := byte_offset + index * bytes_per_element
		if byte_index >= 0 && byte_index + bytes_per_element <= bytes.len {
			typed_array_write_element_bytes(mut bytes, byte_index, view.text, item)!
		}
	}
	updated := typed_array_buffer_with_raw_bytes(buffer, bytes)
	runtime.assign_name(buffer_ref.text, runtime.array_buffer_value_with_identity(updated))
}

fn (mut runtime Runtime) sync_typed_array_buffer_value(view Value) ! {
	buffer_value := view.hidden[typed_array_buffer_value_key] or { return }
	if !is_array_buffer_value(buffer_value) {
		return
	}
	buffer := runtime.current_array_buffer_value(buffer_value)
	updated := typed_array_write_items_to_buffer(view, buffer)
	runtime.array_buffer_value_preserve_identity(buffer, updated)
}

fn typed_array_write_items_to_buffer(view Value, buffer Value) Value {
	byte_offset := typed_array_byte_offset_value(view)
	bytes_per_element := typed_array_bytes(view.text)
	mut bytes := buffer.items.clone()
	for index, item in view.items {
		byte_index := byte_offset + index * bytes_per_element
		if byte_index >= 0 && byte_index + bytes_per_element <= bytes.len {
			typed_array_write_element_bytes(mut bytes, byte_index, view.text, item) or {}
		}
	}
	return typed_array_buffer_with_raw_bytes(buffer, bytes)
}

fn typed_array_low_byte(value Value) Value {
	if value.kind == .bigint {
		return number_value(f64(int(value.text.i64()) & 0xff))
	}
	return number_value(to_uint8_number(to_number(value)))
}

fn typed_array_from_iterable(name string, source Value) !Value {
	mut items := []Value{}
	for item in iterable_items(source)! {
		items << typed_array_element(name, item)!
	}
	return typed_array_value_owned(name, items)
}

fn typed_array_from_values(name string, values []Value) !Value {
	mut items := []Value{cap: values.len}
	for value in values {
		items << typed_array_element(name, value)!
	}
	return typed_array_value_owned(name, items)
}

fn (mut runtime Runtime) typed_array_coerce_element(name string, value Value) !Value {
	if is_bigint_typed_array_constructor(name) {
		bigint := runtime.to_bigint_value(value)!
		if runtime.throwing {
			return undefined_value()
		}
		return typed_array_element(name, bigint)
	}
	number := runtime.to_number_value(value)!
	if runtime.throwing {
		return undefined_value()
	}
	return typed_array_element(name, number_value(number))
}

fn typed_array_element(name string, value Value) !Value {
	if is_bigint_typed_array_constructor(name) {
		if value.kind == .undefined {
			return bigint_value('0')
		}
		raw := bigint_to_u64_wrapped(value)!
		if name == 'BigUint64Array' {
			return bigint_value(raw.str())
		}
		return bigint_from_signed_u64(raw)
	}
	number := to_number(value)
	if name == 'Float32Array' {
		return number_value(f64(f32(number)))
	}
	if name == 'Float16Array' {
		return number_value(math_f16round_value(number))
	}
	if name == 'Float64Array' {
		return number_value(number)
	}
	if is_nan_number(number) {
		return number_value(0)
	}
	return match name {
		'Int8Array' { number_value(to_int8_typed_number(number)) }
		'Uint8Array' { number_value(to_uint8_number(number)) }
		'Uint8ClampedArray' { number_value(to_uint8_clamped_number(number)) }
		'Int16Array' { number_value(to_int16_typed_number(number)) }
		'Uint16Array' { number_value(to_uint16_number(number)) }
		'Int32Array' { number_value(f64(to_int32_value(number_value(number)))) }
		'Uint32Array' { number_value(f64(to_uint32_value(number_value(number)))) }
		else { number_value(number) }
	}
}

fn typed_array_zero_element(name string) Value {
	if is_bigint_typed_array_constructor(name) {
		return bigint_value('0')
	}
	return number_value(0)
}

fn typed_array_bytes(name string) int {
	return match name {
		'Int8Array', 'Uint8Array', 'Uint8ClampedArray' { 1 }
		'Int16Array', 'Uint16Array', 'Float16Array' { 2 }
		'Int32Array', 'Uint32Array', 'Float32Array' { 4 }
		'BigInt64Array', 'BigUint64Array', 'Float64Array' { 8 }
		else { 0 }
	}
}

fn (mut runtime Runtime) call_typed_array_member(target Expr, base Value, args []Expr) !Value {
	return match target.value {
		'at' { runtime.typed_array_at(base, args) }
		'slice' { runtime.typed_array_slice(target, base, args) }
		'subarray' { runtime.typed_array_subarray(target, base, args) }
		'set' { runtime.typed_array_set(target, base, args) }
		'setFromBase64' { runtime.typed_array_set_from_base64(target, base, args) }
		'setFromHex' { runtime.typed_array_set_from_hex(target, base, args) }
		'toBase64' { runtime.typed_array_to_base64(base, args) }
		'toHex' { runtime.typed_array_to_hex(base) }
		'every' { runtime.typed_array_every(base, args) }
		'forEach' { runtime.typed_array_for_each(base, args) }
		'some' { runtime.typed_array_some(base, args) }
		'toReversed' { runtime.typed_array_to_reversed_values(base) }
		'toSorted' { runtime.typed_array_to_sorted(base, args) }
		'with' { runtime.typed_array_with_value(target, base, args) }
		'fill' { runtime.typed_array_fill(target, base, args) }
		'copyWithin' { runtime.typed_array_copy_within(target, base, args) }
		'reverse' { runtime.typed_array_reverse(target, base) }
		'sort' { runtime.typed_array_sort(target, base, args) }
		'map' { runtime.typed_array_map(base, args) }
		'filter' { runtime.typed_array_filter(base, args) }
		'find' { runtime.typed_array_find(base, args) }
		'findIndex' { runtime.typed_array_find_index(base, args) }
		'findLast' { runtime.typed_array_find_last(base, args) }
		'findLastIndex' { runtime.typed_array_find_last_index(base, args) }
		'reduce' { runtime.typed_array_reduce(base, args) }
		'reduceRight' { runtime.typed_array_reduce_right(base, args) }
		'join' { runtime.typed_array_join(target, base, args) }
		'toLocaleString' { runtime.typed_array_to_locale_string(base) }
		'includes' { runtime.typed_array_includes(target, base, args) }
		'indexOf' { runtime.typed_array_index_of(target, base, args) }
		'lastIndexOf' { runtime.typed_array_last_index_of(target, base, args) }
		'keys' { runtime.typed_array_keys(base) }
		'values' { runtime.typed_array_values(base) }
		'entries' { runtime.typed_array_entries(base) }
		else { error('unsupported ${base.text}.prototype.${target.value}') }
	}
}

fn (mut runtime Runtime) typed_array_values(base Value) !Value {
	runtime.typed_array_validate_read_target(base, 'TypedArray.prototype.values')!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.iterator_object_from_source_with_kind(base, '', true)
}

fn (mut runtime Runtime) typed_array_keys(base Value) !Value {
	runtime.typed_array_validate_read_target(base, 'TypedArray.prototype.keys')!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.iterator_object_from_source_with_kind(base, 'key', true)
}

fn (mut runtime Runtime) typed_array_entries(base Value) !Value {
	runtime.typed_array_validate_read_target(base, 'TypedArray.prototype.entries')!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.iterator_object_from_source_with_kind(base, 'entry', true)
}

fn (mut runtime Runtime) typed_array_to_hex(base Value) !Value {
	if base.text != 'Uint8Array' {
		return runtime.throw_type_error('Uint8Array.prototype.toHex receiver is not a Uint8Array')
	}
	runtime.typed_array_validate_read_target(base, 'Uint8Array.prototype.toHex')!
	if runtime.throwing {
		return undefined_value()
	}
	return uint8_array_to_hex_value(base)
}

fn (mut runtime Runtime) typed_array_to_base64(base Value, args []Expr) !Value {
	if base.text != 'Uint8Array' {
		return runtime.throw_type_error('Uint8Array.prototype.toBase64 receiver is not a Uint8Array')
	}
	runtime.typed_array_validate_read_target(base, 'Uint8Array.prototype.toBase64')!
	if runtime.throwing {
		return undefined_value()
	}
	options_value := if args.len > 0 { runtime.eval_expr(args[0])! } else { undefined_value() }
	if runtime.throwing {
		return undefined_value()
	}
	options := runtime.uint8_base64_encode_options(options_value)!
	if runtime.throwing {
		return undefined_value()
	}
	return uint8_array_to_base64_value(base, options)
}

fn (mut runtime Runtime) typed_array_set_from_hex(target Expr, base Value, args []Expr) !Value {
	if base.text != 'Uint8Array' {
		return runtime.throw_type_error('Uint8Array.prototype.setFromHex receiver is not a Uint8Array')
	}
	runtime.typed_array_validate_write_target(base, 'Uint8Array.prototype.setFromHex')!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.uint8_array_set_from_hex(target, base, args)
}

fn (mut runtime Runtime) typed_array_set_from_base64(target Expr, base Value, args []Expr) !Value {
	if base.text != 'Uint8Array' {
		return runtime.throw_type_error('Uint8Array.prototype.setFromBase64 receiver is not a Uint8Array')
	}
	runtime.typed_array_validate_write_target(base, 'Uint8Array.prototype.setFromBase64')!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.uint8_array_set_from_base64(target, base, args)
}

fn (mut runtime Runtime) typed_array_map(base Value, args []Expr) !Value {
	return runtime.typed_array_map_values(base, runtime.eval_argument_values(args)!)
}

fn (mut runtime Runtime) typed_array_filter(base Value, args []Expr) !Value {
	return runtime.typed_array_filter_values(base, runtime.eval_argument_values(args)!)
}
