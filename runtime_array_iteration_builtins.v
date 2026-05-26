module veloscript_core

import math

fn (mut runtime Runtime) array_includes(base Value, args []Expr) !Value {
	return runtime.array_includes_values(base, runtime.eval_argument_values(args)!)
}

fn (mut runtime Runtime) call_array_prototype_native_values(name string, receiver Value, values []Value) !Value {
	return match name {
		'at' { runtime.array_at_values(receiver, values) }
		'copyWithin' { runtime.array_copy_within_values(receiver, values) }
		'concat' { runtime.array_concat_values(receiver, values) }
		'entries' { runtime.array_entries_values(receiver) }
		'every' { runtime.array_every_values(receiver, values) }
		'fill' { runtime.array_fill_values(receiver, values) }
		'filter' { runtime.array_filter_values(receiver, values) }
		'find' { runtime.array_find_values(receiver, values) }
		'findIndex' { runtime.array_find_index_values(receiver, values) }
		'findLast' { runtime.array_find_last_values(receiver, values) }
		'findLastIndex' { runtime.array_find_last_index_values(receiver, values) }
		'flat' { runtime.array_flat_values(receiver, values) }
		'flatMap' { runtime.array_flat_map_values(receiver, values) }
		'forEach' { runtime.array_for_each_values(receiver, values) }
		'includes' { runtime.array_includes_values(receiver, values) }
		'indexOf' { runtime.array_index_of_values(receiver, values) }
		'join' { runtime.array_join_values(receiver, values) }
		'keys' { runtime.array_keys_values(receiver) }
		'lastIndexOf' { runtime.array_last_index_of_values(receiver, values) }
		'map' { runtime.array_map_values(receiver, values) }
		'push' { runtime.array_push_values(receiver, values) }
		'reduce' { runtime.array_reduce_values(receiver, values) }
		'reduceRight' { runtime.array_reduce_right_values(receiver, values) }
		'slice' { runtime.array_slice_values(receiver, values) }
		'some' { runtime.array_some_values(receiver, values) }
		'toLocaleString' { runtime.array_to_locale_string_values(receiver) }
		'toReversed' { runtime.array_to_reversed_values(receiver) }
		'toSorted' { runtime.array_to_sorted_values(receiver, values) }
		'toSpliced' { runtime.array_to_spliced_values(receiver, values) }
		'toString' { runtime.array_to_string_values(receiver) }
		'values' { runtime.array_values_values(receiver) }
		'with' { runtime.array_with_values(receiver, values) }
		else { error('unsupported Array.prototype.${name}') }
	}
}

fn (mut runtime Runtime) array_includes_values(receiver Value, values []Value) !Value {
	if receiver.is_nullish() {
		return error('Array.prototype.includes receiver is not object coercible')
	}
	length_number := runtime.array_like_length_number_value(receiver)!
	needle := if values.len > 0 { values[0] } else { undefined_value() }
	if length_number <= 0 {
		return bool_value(false)
	}
	from_was_object := values.len > 1 && values[1].kind == .object
	from_number := if values.len > 1 { runtime.to_number_value(values[1])! } else { 0.0 }
	if runtime.throwing {
		return undefined_value()
	}
	if length_number > 1_000_000 && receiver.kind == .object {
		start_number := array_includes_start_number(from_number, length_number)
		return array_like_sparse_includes(receiver, needle, start_number, length_number)
	}
	length := int(length_number)
	start := if values.len > 1 {
		array_includes_start_index(from_number, length)
	} else {
		0
	}
	if is_typed_array_value(receiver) && from_was_object
		&& object_property_lookup(receiver, 'fixedLength').truthy() {
		return bool_value(needle.kind == .undefined)
	}
	if is_typed_array_value(receiver) && needle.kind == .undefined && from_was_object {
		return bool_value(true)
	}
	for index in start .. length {
		item := runtime.array_like_index_value(receiver, index)!
		if runtime.throwing {
			return undefined_value()
		}
		if same_value_zero(item, needle) {
			return bool_value(true)
		}
	}
	return bool_value(false)
}

fn array_like_sparse_includes(receiver Value, needle Value, start_number f64, length_number f64) !Value {
	for key in receiver.fields.keys() {
		if !decimal_index_key_in_range(key, start_number, length_number) {
			continue
		}
		if same_value_zero(receiver.fields[key], needle) {
			return bool_value(true)
		}
	}
	for key in receiver.hidden.keys() {
		if !decimal_index_key_in_range(key, start_number, length_number) {
			continue
		}
		if same_value_zero(receiver.hidden[key], needle) {
			return bool_value(true)
		}
	}
	return bool_value(false)
}

fn decimal_index_key_in_range(key string, start f64, length f64) bool {
	if key == '' {
		return false
	}
	for ch in key {
		if ch < `0` || ch > `9` {
			return false
		}
	}
	index := key.f64()
	return index >= start && index < length
}

fn array_includes_start_number(from_number f64, length f64) f64 {
	if is_nan_number(from_number) || from_number == 0 {
		return 0
	}
	if !is_finite_number(from_number) {
		if from_number < 0 {
			return 0
		}
		return length
	}
	truncated := math.trunc(from_number)
	if truncated >= length {
		return length
	}
	if truncated <= -length {
		return 0
	}
	if truncated < 0 {
		start := length + truncated
		if start < 0 {
			return 0
		}
		return start
	}
	return truncated
}

fn (mut runtime Runtime) array_join_values(receiver Value, values []Value) !Value {
	if receiver.is_nullish() {
		return error('Array.prototype.join receiver is not object coercible')
	}
	items := runtime.array_like_items_value(receiver)!
	separator := if values.len > 0 { array_join_separator(values[0]) } else { ',' }
	return string_value(array_join_text(items, separator))
}

fn (mut runtime Runtime) array_map_values(receiver Value, values []Value) !Value {
	if receiver.is_nullish() {
		return error('Array.prototype.map receiver is not object coercible')
	}
	if values.len == 0 || !is_callable(values[0]) {
		return error('Array.prototype.map callback must be callable')
	}
	callback := values[0]
	this_arg := if values.len > 1 { values[1] } else { undefined_value() }
	length := runtime.array_like_length_value(receiver)!
	mut out := []Value{cap: length}
	for index in 0 .. length {
		item := runtime.array_like_index_value(receiver, index)!
		out << runtime.call_callable_value(callback, [item, number_value(index), receiver],
			this_arg)!
	}
	return array_value(out)
}

fn (mut runtime Runtime) array_push_values(receiver Value, values []Value) !Value {
	if receiver.kind != .array {
		return number_value(runtime.array_like_length_value(receiver)! + values.len)
	}
	mut items := receiver.items.clone()
	items << values
	return number_value(items.len)
}

fn (mut runtime Runtime) array_like_items_value(receiver Value) ![]Value {
	length := runtime.array_like_length_value(receiver)!
	mut items := []Value{cap: length}
	for index in 0 .. length {
		items << runtime.array_like_index_value(receiver, index)!
	}
	return items
}

fn (mut runtime Runtime) array_like_length_value(receiver Value) !int {
	return int(runtime.array_like_length_number_value(receiver)!)
}

fn (mut runtime Runtime) array_like_length_number_value(receiver Value) !f64 {
	if is_typed_array_value(receiver) {
		return f64(runtime.typed_array_current_length(receiver))
	}
	if receiver.kind == .array && receiver.text == 'Arguments' {
		return runtime.array_like_length_from_value(object_property_lookup(receiver, 'length'))!
	}
	if receiver.kind == .array {
		return f64(array_logical_length(receiver))
	}
	if receiver.kind == .str {
		return f64(receiver.text.len)
	}
	if prototype := runtime.array_like_primitive_prototype(receiver) {
		length_value := object_property_lookup(prototype, 'length')
		return runtime.array_like_length_from_value(length_value)!
	}
	length_value := if receiver.kind == .proxy {
		runtime.proxy_get(receiver, 'length')!
	} else if receiver.kind in [.object, .array, .func, .native_func] {
		runtime.object_get_property_value(receiver, 'length')!
	} else {
		object_property_lookup(receiver, 'length')
	}
	return runtime.array_like_length_from_value(length_value)
}

fn (mut runtime Runtime) array_like_length_from_value(length_value Value) !f64 {
	number := runtime.to_number_value(length_value)!
	if runtime.throwing {
		return 0.0
	}
	if is_nan_number(number) || number <= 0 || !is_finite_number(number) {
		if number == math.inf(1) {
			return js_max_safe_integer
		}
		return 0
	}
	if number > js_max_safe_integer {
		return js_max_safe_integer
	}
	return math.trunc(number)
}

fn (runtime Runtime) array_like_has_property(receiver Value, key string) bool {
	if receiver.kind == .array {
		if has_own_property(receiver, key) {
			return true
		}
		return stored_own_property_exists(runtime.current_array_prototype(), key)
	}
	if has_property(receiver, key) {
		return true
	}
	if array_like_string_object_index_exists(receiver, key) {
		return true
	}
	if receiver.kind == .str && array_like_string_index_exists(receiver.text, key) {
		return true
	}
	if prototype := runtime.array_like_primitive_prototype(receiver) {
		return stored_own_property_exists(prototype, key)
	}
	if receiver.kind in [.object, .func, .native_func, .date] {
		return runtime.current_object_prototype_property(key).kind != .undefined
	}
	return false
}

fn (mut runtime Runtime) array_like_index_value(receiver Value, index int) !Value {
	if is_typed_array_value(receiver) {
		return runtime.typed_array_current_index_value(receiver, index)
	}
	if receiver.kind == .proxy {
		return runtime.proxy_get(receiver, index.str())
	}
	if receiver.kind == .array {
		return runtime.array_like_array_index_value(receiver, index)
	}
	if receiver.kind == .object || receiver.kind == .array || receiver.kind == .func
		|| receiver.kind == .native_func || receiver.kind == .date {
		return runtime.object_get_property_value(receiver, index.str())
	}
	if receiver.kind == .str {
		item := runtime.read_index(receiver, number_value(index))!
		if item.kind != .undefined {
			return item
		}
	}
	if prototype := runtime.array_like_primitive_prototype(receiver) {
		return object_property_lookup(prototype, index.str())
	}
	return runtime.read_index(receiver, number_value(index))!
}

fn (mut runtime Runtime) array_like_array_index_value(receiver Value, index int) !Value {
	key := index.str()
	if has_own_property(receiver, key) {
		return runtime.object_get_property_value(receiver, key)
	}
	prototype := runtime.current_array_prototype()
	if stored_own_property_exists(prototype, key) {
		return runtime.object_get_property_value(prototype, key)
	}
	return undefined_value()
}

fn (runtime Runtime) array_like_primitive_prototype(receiver Value) ?Value {
	return match receiver.kind {
		.boolean {
			runtime.current_constructor_prototype('Boolean', builtin_boolean_prototype_object())
		}
		.number {
			runtime.current_constructor_prototype('Number', builtin_number_prototype_object())
		}
		.str {
			runtime.current_constructor_prototype('String', builtin_string_prototype_object())
		}
		else {
			none
		}
	}
}

fn array_like_string_index_exists(text string, key string) bool {
	if !is_array_index_property_key(key) {
		return false
	}
	index := int(key.i64())
	return index >= 0 && index < text.len
}

fn array_like_string_object_index_exists(receiver Value, key string) bool {
	if receiver.kind != .object || receiver.text != 'String' {
		return false
	}
	inner := object_property_lookup(receiver, 'value')
	if inner.kind != .str {
		return false
	}
	return array_like_string_index_exists(inner.text, key)
}

fn array_like_sparse_indices(receiver Value, length_number f64) []int {
	mut seen := map[int]bool{}
	collect_sparse_index_keys(receiver.fields, length_number, mut seen)
	collect_sparse_index_keys(receiver.hidden, length_number, mut seen)
	collect_sparse_index_keys(receiver.proto_fields, length_number, mut seen)
	collect_sparse_index_keys(receiver.proto_hidden, length_number, mut seen)
	mut indices := seen.keys()
	indices.sort()
	return indices
}

fn collect_sparse_index_keys(values map[string]Value, length_number f64, mut seen map[int]bool) {
	for key in values.keys() {
		if !decimal_index_key_in_range(key, 0.0, length_number) {
			continue
		}
		seen[int(key.i64())] = true
	}
}

fn (mut runtime Runtime) array_fill_values(receiver Value, values []Value) !Value {
	if receiver.is_nullish() {
		return runtime.throw_type_error('Array.prototype.fill receiver is not object coercible')
	}
	length := runtime.array_like_length_number_value(receiver)!
	if runtime.throwing {
		return undefined_value()
	}
	value := if values.len > 0 { values[0] } else { undefined_value() }
	start := runtime.array_fill_index(values, 1, length, 0.0, false)!
	final := runtime.array_fill_index(values, 2, length, length, true)!
	count := final - start
	if count <= 0 {
		return receiver
	}
	if count > f64(runtime.policy.max_array_items) {
		return runtime.throw_js_error('RangeError', 'Array.prototype.fill range too large')
	}
	if receiver.kind == .array {
		return array_fill_array(receiver, value, start, final)
	}
	if receiver.kind in [.object, .func, .native_func] {
		return array_fill_object(receiver, value, start, final)
	}
	return receiver
}

fn (mut runtime Runtime) array_fill_index(values []Value, index int, length f64, default_value f64, undefined_uses_default bool) !f64 {
	if index >= values.len {
		return default_value
	}
	if undefined_uses_default && values[index].kind == .undefined {
		return default_value
	}
	number := runtime.to_number_value(values[index])!
	if runtime.throwing {
		return 0.0
	}
	return clamp_array_fill_index(number, length)
}

fn clamp_array_fill_index(number f64, length f64) f64 {
	if is_nan_number(number) || number == 0 {
		return 0.0
	}
	if !is_finite_number(number) {
		if number < 0 {
			return 0.0
		}
		return length
	}
	truncated := math.trunc(number)
	if truncated < 0 {
		adjusted := length + truncated
		if adjusted < 0 {
			return 0.0
		}
		return adjusted
	}
	if truncated > length {
		return length
	}
	return truncated
}

fn array_fill_array(receiver Value, value Value, start f64, final f64) Value {
	mut items := receiver.items.clone()
	mut index := start
	for index < final && index < f64(items.len) {
		items[int(index)] = value
		index += 1.0
	}
	return array_value_preserve_metadata(receiver, items)
}

fn array_fill_object(receiver Value, value Value, start f64, final f64) Value {
	mut fields := receiver.fields.clone()
	mut hidden := receiver.hidden.clone()
	mut index := start
	for index < final {
		key := trim_number(index)
		fields[key] = value
		hidden.delete(key)
		index += 1.0
	}
	return value_with_own_properties(receiver, fields, hidden)
}

fn array_includes_start_index(from_number f64, length int) int {
	if is_nan_number(from_number) || from_number == 0 {
		return 0
	}
	if !is_finite_number(from_number) {
		if from_number < 0 {
			return 0
		}
		return length
	}
	truncated := math.trunc(from_number)
	if truncated >= f64(length) {
		return length
	}
	if truncated <= -f64(length) {
		return 0
	}
	if truncated < 0 {
		start := length + int(truncated)
		if start < 0 {
			return 0
		}
		return start
	}
	return int(truncated)
}

fn (mut runtime Runtime) array_index_of(base Value, args []Expr) !Value {
	needle := if args.len > 0 { runtime.eval_expr(args[0])! } else { undefined_value() }
	start := if args.len > 1 {
		array_forward_start_index(to_number(runtime.eval_expr(args[1])!), base.items.len)
	} else {
		0
	}
	for index in start .. base.items.len {
		if strict_equal(base.items[index], needle) {
			return number_value(index)
		}
	}
	return number_value(-1)
}

fn array_forward_start_index(from_number f64, length int) int {
	if is_nan_number(from_number) || from_number == 0 {
		return 0
	}
	if !is_finite_number(from_number) {
		if from_number < 0 {
			return 0
		}
		return length
	}
	return clamp_forward_start(int(math.trunc(from_number)), length)
}

fn clamp_forward_start(index int, length int) int {
	if index >= length {
		return length
	}
	if index < 0 {
		start := length + index
		if start < 0 {
			return 0
		}
		return start
	}
	return index
}

fn (mut runtime Runtime) array_reduce_right(base Value, args []Expr) !Value {
	callback := runtime.array_callback(args)!
	if base.items.len == 0 && args.len < 2 {
		return error('reduceRight of empty array with no initial value')
	}
	array_arg := array_value(base.items)
	mut index := base.items.len - 1
	mut acc := if args.len > 1 {
		runtime.eval_expr(args[1])!
	} else {
		value := base.items[index]
		if index == 0 {
			return value
		}
		index--
		value
	}
	for {
		acc =
			runtime.call_array_reduce_callback(callback, acc, base.items[index], index, array_arg)!
		if index == 0 {
			break
		}
		index--
	}
	return acc
}

fn (mut runtime Runtime) array_last_index_of(base Value, args []Expr) !Value {
	needle := if args.len > 0 { runtime.eval_expr(args[0])! } else { undefined_value() }
	mut index := if args.len > 1 {
		array_backward_start_index(to_number(runtime.eval_expr(args[1])!), base.items.len)
	} else {
		base.items.len - 1
	}
	for index >= 0 {
		if strict_equal(base.items[index], needle) {
			return number_value(index)
		}
		if index == 0 {
			break
		}
		index--
	}
	return number_value(-1)
}

fn array_backward_start_index(from_number f64, length int) int {
	if length == 0 {
		return -1
	}
	if is_nan_number(from_number) {
		return 0
	}
	if !is_finite_number(from_number) {
		if from_number < 0 {
			return -1
		}
		return length - 1
	}
	truncated := int(math.trunc(from_number))
	if truncated >= length {
		return length - 1
	}
	if truncated < 0 {
		return length + truncated
	}
	return truncated
}

fn array_index_keys(length int) Value {
	mut items := []Value{cap: length}
	for index in 0 .. length {
		items << number_value(index)
	}
	return array_value(items)
}

fn array_index_entries(items []Value) Value {
	mut entries := []Value{cap: items.len}
	for index, item in items {
		entries << array_value([number_value(index), item])
	}
	return array_value(entries)
}

fn min_int(left int, right int) int {
	if left < right {
		return left
	}
	return right
}
