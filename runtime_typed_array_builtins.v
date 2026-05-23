module veloscript_core

const typed_array_constructor_names = ['Int8Array', 'Uint8Array', 'Int16Array', 'Uint16Array',
	'Int32Array', 'Uint32Array', 'Uint8ClampedArray', 'BigInt64Array', 'BigUint64Array',
	'Float16Array', 'Float32Array', 'Float64Array']
const typed_array_buffer_ref_key = '__veloscript_typed_array_buffer_ref__'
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
	mut hidden := {
		'BYTES_PER_ELEMENT': number_value(typed_array_bytes(name))
		'from':              static_native_function(name, 'from')
		'of':                static_native_function(name, 'of')
	}
	if name == 'Uint8Array' {
		hidden['fromBase64'] = static_native_function(name, 'fromBase64')
		hidden['fromHex'] = static_native_function(name, 'fromHex')
	}
	return global_native_function(name).with_hidden_static_methods(hidden)
}

fn builtin_typed_array_intrinsic_constructor() Value {
	return function_with_metadata(global_native_function('TypedArray'), 'TypedArray', 0)
}

fn typed_array_value(name string, items []Value) Value {
	return typed_array_value_with_hidden(name, items, {})
}

fn typed_array_value_with_hidden(name string, items []Value, hidden map[string]Value) Value {
	return Value{
		kind:   .array
		text:   name
		items:  items.clone()
		hidden: hidden.clone()
	}
}

fn is_typed_array_value(value Value) bool {
	return value.kind == .array && is_typed_array_constructor(value.text)
}

fn (mut runtime Runtime) new_typed_array(name string, args []Expr) !Value {
	values := runtime.eval_argument_values(args)!
	mut result := runtime.typed_array_constructor_values(name, values)!
	if args.len > 0 && args[0].kind == .identifier && values.len > 0
		&& is_array_buffer_value(values[0]) {
		byte_offset := if values.len > 1 { int(to_number(values[1])) } else { 0 }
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
	if values[0].kind == .number {
		return typed_array_with_length(name, int(values[0].number))!
	}
	return typed_array_from_iterable(name, values[0])
}

fn (mut runtime Runtime) typed_array_constructor_values(name string, values []Value) !Value {
	if values.len > 0 && values[0].kind == .number {
		runtime.guard_array_items(int(values[0].number), '${name} constructor')!
	}
	result := if values.len > 0 && values[0].kind != .number && !is_array_buffer_value(values[0]) {
		runtime.typed_array_from_iterable_value(name, values[0])!
	} else {
		typed_array_constructor_values(name, values)!
	}
	runtime.guard_array_items(result.items.len, '${name} constructor')!
	return result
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
	if values.len > 2 && values[2].kind != .undefined {
		result = typed_array_value_with_hidden(name, result.items, {
			'fixedLength': bool_value(true)
		})
	}
	return result
}

fn typed_array_items_from_buffer(name string, buffer Value, byte_offset int, length int) ![]Value {
	bytes_per_element := typed_array_bytes(name)
	mut items := []Value{cap: length}
	for index in 0 .. length {
		byte_index := byte_offset + index * bytes_per_element
		if byte_index >= 0 && byte_index < buffer.items.len {
			items << typed_array_element(name, buffer.items[byte_index])!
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

fn typed_array_buffer_value(base Value) Value {
	bytes_per_element := typed_array_bytes(base.text)
	mut bytes := []Value{cap: base.items.len * bytes_per_element}
	for item in base.items {
		bytes << typed_array_low_byte(item)
		for _ in 1 .. bytes_per_element {
			bytes << number_value(0)
		}
	}
	return array_buffer_value(bytes)
}

fn typed_array_with_length(name string, length int) !Value {
	mut items := []Value{cap: length}
	for _ in 0 .. length {
		items << typed_array_zero_element(name)
	}
	return typed_array_value(name, items)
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
		if byte_index >= 0 && byte_index < bytes.len {
			bytes[byte_index] = typed_array_low_byte(item)
		}
	}
	runtime.assign_name(buffer_ref.text, array_buffer_value_preserve_metadata(buffer, bytes))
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
	return typed_array_value(name, items)
}

fn typed_array_from_values(name string, values []Value) !Value {
	mut items := []Value{cap: values.len}
	for value in values {
		items << typed_array_element(name, value)!
	}
	return typed_array_value(name, items)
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
		'Uint8Array', 'Uint8ClampedArray' { number_value(to_uint8_number(number)) }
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

fn to_int8_typed_number(value f64) f64 {
	mut wrapped := int(value) % 256
	if wrapped < 0 {
		wrapped += 256
	}
	if wrapped >= 128 {
		wrapped -= 256
	}
	return f64(wrapped)
}

fn to_uint8_number(value f64) f64 {
	mut wrapped := int(value) % 256
	if wrapped < 0 {
		wrapped += 256
	}
	return f64(wrapped)
}

fn to_int16_typed_number(value f64) f64 {
	mut wrapped := int(value) % 65536
	if wrapped < 0 {
		wrapped += 65536
	}
	if wrapped >= 32768 {
		wrapped -= 65536
	}
	return f64(wrapped)
}

fn to_uint16_number(value f64) f64 {
	mut wrapped := int(value) % 65536
	if wrapped < 0 {
		wrapped += 65536
	}
	return f64(wrapped)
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

fn is_typed_array_static_native(name string) bool {
	for owner in typed_array_constructor_names {
		if name.starts_with('${owner}.') {
			return true
		}
	}
	return false
}

fn (mut runtime Runtime) call_typed_array_static_values(name string, values []Value) !Value {
	owner := typed_array_static_owner(name)
	method := name.all_after('${owner}.')
	return match method {
		'from' {
			if values.len == 0 {
				typed_array_value(owner, [])
			} else {
				runtime.typed_array_from_iterable_value(owner, values[0])!
			}
		}
		'of' {
			typed_array_from_values(owner, values)!
		}
		'fromHex' {
			if owner != 'Uint8Array' {
				return error('unsupported ${owner}.${method}')
			}
			mut text := ''
			if values.len > 0 {
				text = to_js_string(values[0])
			}
			uint8_array_from_hex_value(text)!
		}
		'fromBase64' {
			if owner != 'Uint8Array' {
				return error('unsupported ${owner}.${method}')
			}
			mut text := ''
			if values.len > 0 {
				text = to_js_string(values[0])
			}
			uint8_array_from_base64_value(text)!
		}
		else {
			error('unsupported ${owner}.${method}')
		}
	}
}

fn (mut runtime Runtime) typed_array_from_iterable_value(name string, source Value) !Value {
	items := runtime.typed_array_source_items_value(source)!
	if runtime.throwing {
		return undefined_value()
	}
	mut values := []Value{cap: items.len}
	for item in items {
		values << typed_array_element(name, item)!
	}
	return typed_array_value(name, values)
}

fn (mut runtime Runtime) typed_array_source_items_value(source Value) ![]Value {
	if source.kind == .array {
		count := array_logical_length(source)
		runtime.guard_array_items(count, 'typed array source materialization')!
		mut items := []Value{cap: count}
		for index in 0 .. count {
			items << object_property_value(source, index.str())
		}
		return items
	}
	if source.kind == .object {
		iterator_method := object_property_lookup(source, property_key(symbol_iterator_value()))
		if is_callable(iterator_method) {
			return runtime.iterable_items_value(source)
		}
		length := object_property_lookup(source, 'length')
		if length.kind != .undefined {
			count := int(to_number(length))
			mut items := []Value{cap: count}
			for index in 0 .. count {
				items << object_property_lookup(source, index.str())
			}
			return items
		}
	}
	return runtime.iterable_items_value(source)
}

fn typed_array_static_owner(name string) string {
	for owner in typed_array_constructor_names {
		if name.starts_with('${owner}.') {
			return owner
		}
	}
	return ''
}

fn (mut runtime Runtime) call_typed_array_member(target Expr, base Value, args []Expr) !Value {
	return match target.value {
		'slice', 'subarray' { runtime.typed_array_slice(base, args) }
		'set' { runtime.typed_array_set(target, base, args) }
		'setFromBase64' { runtime.typed_array_set_from_base64(target, base, args) }
		'setFromHex' { runtime.typed_array_set_from_hex(target, base, args) }
		'toBase64' { typed_array_to_base64(base) }
		'toHex' { typed_array_to_hex(base) }
		'toReversed' { typed_array_to_reversed(base) }
		'toSorted' { runtime.typed_array_to_sorted(base, args) }
		'with' { runtime.typed_array_with_value(base, args) }
		'fill' { runtime.typed_array_fill(target, base, args) }
		'copyWithin' { runtime.typed_array_copy_within(target, base, args) }
		'reverse' { runtime.typed_array_reverse(target, base) }
		'sort' { runtime.typed_array_sort(target, base, args) }
		'map' { runtime.typed_array_map(base, args) }
		'filter' { runtime.typed_array_filter(base, args) }
		'includes' { runtime.array_includes(base, args) }
		'indexOf' { runtime.array_index_of(base, args) }
		'lastIndexOf' { runtime.array_last_index_of(base, args) }
		'keys' { runtime.typed_array_keys(base) }
		'values' { runtime.iterator_object_from_items_with_detach(base.items, true) }
		'entries' { runtime.typed_array_entries(base) }
		else { error('unsupported ${base.text}.prototype.${target.value}') }
	}
}

fn (mut runtime Runtime) typed_array_keys(base Value) Value {
	mut items := []Value{cap: base.items.len}
	for index in 0 .. base.items.len {
		items << number_value(index)
	}
	return runtime.iterator_object_from_items_with_detach(items, true)
}

fn (mut runtime Runtime) typed_array_entries(base Value) Value {
	mut entries := []Value{cap: base.items.len}
	for index, item in base.items {
		entries << array_value([number_value(index), item])
	}
	return runtime.iterator_object_from_items_with_detach(entries, true)
}

fn typed_array_to_hex(base Value) !Value {
	if base.text != 'Uint8Array' {
		return error('unsupported ${base.text}.prototype.toHex')
	}
	return uint8_array_to_hex_value(base)
}

fn typed_array_to_base64(base Value) !Value {
	if base.text != 'Uint8Array' {
		return error('unsupported ${base.text}.prototype.toBase64')
	}
	return uint8_array_to_base64_value(base)
}

fn (mut runtime Runtime) typed_array_set_from_hex(target Expr, base Value, args []Expr) !Value {
	if base.text != 'Uint8Array' {
		return error('unsupported ${base.text}.prototype.setFromHex')
	}
	return runtime.uint8_array_set_from_hex(target, base, args)
}

fn (mut runtime Runtime) typed_array_set_from_base64(target Expr, base Value, args []Expr) !Value {
	if base.text != 'Uint8Array' {
		return error('unsupported ${base.text}.prototype.setFromBase64')
	}
	return runtime.uint8_array_set_from_base64(target, base, args)
}

fn (mut runtime Runtime) typed_array_slice(base Value, args []Expr) !Value {
	start := if args.len > 0 { int(to_number(runtime.eval_expr(args[0])!)) } else { 0 }
	end := if args.len > 1 { int(to_number(runtime.eval_expr(args[1])!)) } else { base.items.len }
	from := clamp_index(start, base.items.len)
	to := clamp_index(end, base.items.len)
	if to < from {
		return typed_array_value(base.text, [])
	}
	return typed_array_value(base.text, base.items[from..to])
}

fn (mut runtime Runtime) typed_array_map(base Value, args []Expr) !Value {
	callback, this_arg := runtime.array_callback_context(args)!
	mut mapped := []Value{cap: base.items.len}
	for index, item in base.items {
		value := runtime.call_array_callback(callback, this_arg, item, index, base)!
		mapped << typed_array_element(base.text, value)!
	}
	return typed_array_value(base.text, mapped)
}

fn (mut runtime Runtime) typed_array_filter(base Value, args []Expr) !Value {
	callback, this_arg := runtime.array_callback_context(args)!
	mut filtered := []Value{}
	for index, item in base.items {
		if runtime.call_array_callback(callback, this_arg, item, index, base)!.truthy() {
			filtered << item
		}
	}
	return typed_array_value(base.text, filtered)
}

fn (mut runtime Runtime) typed_array_set(target Expr, base Value, args []Expr) !Value {
	receiver := array_receiver_name(target, 'set')!
	if args.len == 0 {
		return undefined_value()
	}
	source := iterable_items(runtime.eval_expr(args[0])!)!
	offset := if args.len > 1 { int(to_number(runtime.eval_expr(args[1])!)) } else { 0 }
	if offset < 0 || offset + source.len > base.items.len {
		return error('typed array set source out of bounds')
	}
	mut items := base.items.clone()
	for index, value in source {
		items[offset + index] = typed_array_element(base.text, value)!
	}
	runtime.assign_name(receiver, typed_array_value(base.text, items))
	return undefined_value()
}

fn (mut runtime Runtime) typed_array_fill(target Expr, base Value, args []Expr) !Value {
	receiver := array_receiver_name(target, 'fill')!
	value := if args.len > 0 {
		typed_array_element(base.text, runtime.eval_expr(args[0])!)!
	} else {
		typed_array_element(base.text, undefined_value())!
	}
	start := if args.len > 1 { int(to_number(runtime.eval_expr(args[1])!)) } else { 0 }
	end := if args.len > 2 { int(to_number(runtime.eval_expr(args[2])!)) } else { base.items.len }
	from := clamp_index(start, base.items.len)
	to := clamp_index(end, base.items.len)
	mut items := base.items.clone()
	for index in from .. to {
		items[index] = value
	}
	result := typed_array_value(base.text, items)
	runtime.assign_name(receiver, result)
	return result
}

fn (mut runtime Runtime) typed_array_copy_within(target Expr, base Value, args []Expr) !Value {
	receiver := array_receiver_name(target, 'copyWithin')!
	length := base.items.len
	to := if args.len > 0 {
		clamp_index(int(to_number(runtime.eval_expr(args[0])!)), length)
	} else {
		0
	}
	from := if args.len > 1 {
		clamp_index(int(to_number(runtime.eval_expr(args[1])!)), length)
	} else {
		0
	}
	final := if args.len > 2 {
		clamp_index(int(to_number(runtime.eval_expr(args[2])!)), length)
	} else {
		length
	}
	count := min_int(final - from, length - to)
	mut items := base.items.clone()
	if count > 0 {
		snapshot := items[from..from + count].clone()
		for offset, item in snapshot {
			items[to + offset] = item
		}
	}
	result := typed_array_value(base.text, items)
	runtime.assign_name(receiver, result)
	return result
}

fn (mut runtime Runtime) assign_typed_array_receiver(target Expr, value Value) {
	if target.args.len > 0 && target.args[0].kind == .identifier {
		runtime.assign_name(target.args[0].value, value)
	}
}

fn typed_array_to_reversed(base Value) Value {
	mut items := base.items.clone()
	for left := 0; left < items.len / 2; left++ {
		right := items.len - 1 - left
		tmp := items[left]
		items[left] = items[right]
		items[right] = tmp
	}
	return typed_array_value(base.text, items)
}

fn (mut runtime Runtime) typed_array_reverse(target Expr, base Value) !Value {
	receiver := array_receiver_name(target, 'reverse')!
	result := typed_array_to_reversed(base)
	runtime.assign_name(receiver, result)
	return result
}

fn (mut runtime Runtime) typed_array_to_sorted(base Value, args []Expr) !Value {
	mut comparator := undefined_value()
	if args.len > 0 {
		comparator = runtime.eval_expr(args[0])!
		if comparator.kind != .undefined && comparator.kind != .func {
			return error('typed array toSorted comparator must be a function')
		}
	}
	mut items := base.items.clone()
	runtime.sort_typed_array_items(mut items, comparator)!
	return typed_array_value(base.text, items)
}

fn (mut runtime Runtime) typed_array_sort(target Expr, base Value, args []Expr) !Value {
	receiver := array_receiver_name(target, 'sort')!
	result := runtime.typed_array_to_sorted(base, args)!
	runtime.assign_name(receiver, result)
	return result
}

fn (mut runtime Runtime) typed_array_with_value(base Value, args []Expr) !Value {
	if args.len < 2 {
		return error('typed array with requires index and value')
	}
	index := relative_index(int(to_number(runtime.eval_expr(args[0])!)), base.items.len)
	if index < 0 || index >= base.items.len {
		return error('typed array with index out of range')
	}
	mut items := base.items.clone()
	items[index] = typed_array_element(base.text, runtime.eval_expr(args[1])!)!
	return typed_array_value(base.text, items)
}

fn (mut runtime Runtime) sort_typed_array_items(mut items []Value, comparator Value) ! {
	for index in 1 .. items.len {
		current := items[index]
		mut cursor := index - 1
		for cursor >= 0 {
			if !runtime.typed_array_sort_should_swap(items[cursor], current, comparator)! {
				break
			}
			items[cursor + 1] = items[cursor]
			if cursor == 0 {
				cursor = -1
			} else {
				cursor--
			}
		}
		items[cursor + 1] = current
	}
}

fn (mut runtime Runtime) typed_array_sort_should_swap(left Value, right Value, comparator Value) !bool {
	if comparator.kind == .func {
		result := runtime.call_user_function_values(comparator, [left, right], undefined_value(),
			false)!
		return result.number > 0
	}
	left_nan := is_nan_number(left.number)
	right_nan := is_nan_number(right.number)
	if left_nan || right_nan {
		return left_nan && !right_nan
	}
	return left.number > right.number
}
