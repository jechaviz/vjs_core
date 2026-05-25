module veloscript_core

import math

fn array_constructor_values(values []Value) Value {
	if values.len == 1 && values[0].kind == .number && is_array_length(values[0].number) {
		return array_value_preserve_metadata_with_length(array_value([]), [], int(values[0].number))
	}
	return array_value(values)
}

fn (mut runtime Runtime) array_constructor_values(values []Value) !Value {
	if values.len == 1 && values[0].kind == .number {
		if is_array_length(values[0].number) {
			length := int(values[0].number)
			runtime.guard_array_items(length, 'Array constructor')!
			return runtime.array_value_with_length([], length)
		}
		return runtime.throw_js_error('RangeError', 'Invalid array length')
	}
	return runtime.array_value(values)
}

fn is_array_length(value f64) bool {
	return is_integer_number(value) && value >= 0
}

fn (mut runtime Runtime) call_array_member(target Expr, base Value, args []Expr) !Value {
	if is_typed_array_value(base)
		&& target.value in ['slice', 'subarray', 'set', 'setFromBase64', 'setFromHex', 'toBase64', 'toHex', 'toReversed', 'toSorted', 'with', 'fill', 'copyWithin', 'reverse', 'sort', 'map', 'filter', 'includes', 'indexOf', 'lastIndexOf', 'keys', 'values', 'entries'] {
		return runtime.call_typed_array_member(target, base, args)!
	}
	if stored_own_property_exists(base, target.value) {
		method := runtime.object_get_property_value(base, target.value)!
		if method.kind == .func {
			return runtime.call_user_function(method, args, base, false)
		}
		if method.kind == .native_func {
			return runtime.call_native_function_values_with_this(method,
				runtime.eval_argument_values(args)!, base)
		}
	}
	method := object_property_lookup(base, target.value)
	if method.kind == .func {
		return runtime.call_user_function(method, args, base, false)
	}
	if method.kind == .native_func && !is_array_prototype_native(method.text)
		&& !array_member_prefers_builtin(target.value, method) {
		return runtime.call_native_function_values_with_this(method,
			runtime.eval_argument_values(args)!, base)
	}
	match target.value {
		'push' {
			receiver := array_receiver_name(target, 'push')!
			mut items := base.items.clone()
			items << runtime.eval_argument_values(args)!
			runtime.assign_name(receiver, array_value(items))
			return number_value(items.len)
		}
		'pop' {
			receiver := array_receiver_name(target, 'pop')!
			mut items := base.items.clone()
			value := if items.len == 0 { undefined_value() } else { items[items.len - 1] }
			if items.len > 0 {
				items.delete(items.len - 1)
			}
			runtime.assign_name(receiver, array_value(items))
			return value
		}
		'shift' {
			receiver := array_receiver_name(target, 'shift')!
			mut items := base.items.clone()
			value := if items.len == 0 { undefined_value() } else { items[0] }
			if items.len > 0 {
				items.delete(0)
			}
			runtime.assign_name(receiver, array_value(items))
			return value
		}
		'unshift' {
			receiver := array_receiver_name(target, 'unshift')!
			mut items := runtime.eval_argument_values(args)!
			items << base.items
			runtime.assign_name(receiver, array_value(items))
			return number_value(items.len)
		}
		'concat' {
			return runtime.array_concat_values(base, runtime.eval_argument_values(args)!)
		}
		'reverse' {
			receiver := array_receiver_name(target, 'reverse')!
			mut items := base.items.clone()
			for left := 0; left < items.len / 2; left++ {
				right := items.len - 1 - left
				tmp := items[left]
				items[left] = items[right]
				items[right] = tmp
			}
			value := array_value(items)
			runtime.assign_name(receiver, value)
			return value
		}
		'fill' {
			result := runtime.array_fill_values(base, runtime.eval_argument_values(args)!)!
			if target.args.len > 0 && target.args[0].kind == .identifier {
				runtime.assign_name(target.args[0].value, result)
			}
			return result
		}
		'sort' {
			receiver := array_receiver_name(target, 'sort')!
			mut comparator := undefined_value()
			if args.len > 0 {
				comparator = runtime.eval_expr(args[0])!
				if comparator.kind != .undefined && comparator.kind != .func {
					return error('array sort comparator must be a function')
				}
			}
			mut items := base.items.clone()
			runtime.sort_array_items(mut items, comparator)!
			result := array_value(items)
			runtime.assign_name(receiver, result)
			return result
		}
		'toSorted' {
			mut comparator := undefined_value()
			if args.len > 0 {
				comparator = runtime.eval_expr(args[0])!
				if comparator.kind != .undefined && comparator.kind != .func {
					return error('array toSorted comparator must be a function')
				}
			}
			mut items := base.items.clone()
			runtime.sort_array_items(mut items, comparator)!
			return array_value(items)
		}
		'join' {
			sep := if args.len > 0 {
				array_join_separator(runtime.eval_expr(args[0])!)
			} else {
				','
			}
			return string_value(array_join_value(base, sep))
		}
		'toString' {
			if base.text == 'Arguments' {
				return string_value('[object Arguments]')
			}
			return string_value(array_join_value(base, ','))
		}
		'toLocaleString' {
			return string_value(runtime.array_to_locale_string(base.items)!)
		}
		'at' {
			return runtime.array_at_values(base, runtime.eval_argument_values(args)!)
		}
		'slice' {
			values := runtime.eval_argument_values(args)!
			start_number := if values.len > 0 { runtime.to_number_value(values[0])! } else { 0.0 }
			end_number := if values.len > 1 && values[1].kind != .undefined {
				runtime.to_number_value(values[1])!
			} else {
				f64(base.items.len)
			}
			from := clamp_index_number(start_number, base.items.len)
			to := clamp_index_number(end_number, base.items.len)
			if to < from {
				return array_value([])
			}
			return array_value(base.items[from..to])
		}
		'splice' {
			return runtime.array_splice(target, base, args)!
		}
		'map' {
			return runtime.array_map(base, args)!
		}
		'flatMap' {
			return runtime.array_flat_map(base, args)!
		}
		'filter' {
			return runtime.array_filter(base, args)!
		}
		'forEach' {
			return runtime.array_for_each(base, args)!
		}
		'some' {
			return runtime.array_some(base, args)!
		}
		'every' {
			return runtime.array_every(base, args)!
		}
		'find' {
			return runtime.array_find(base, args)!
		}
		'findIndex' {
			return runtime.array_find_index(base, args)!
		}
		'findLast' {
			return runtime.array_find_last(base, args)!
		}
		'findLastIndex' {
			return runtime.array_find_last_index(base, args)!
		}
		'flat' {
			return runtime.array_flat(base, args)!
		}
		'reduce' {
			callback := runtime.array_callback(args)!
			if base.items.len == 0 && args.len < 2 {
				return error('reduce of empty array with no initial value')
			}
			array_arg := array_value(base.items)
			mut index := 0
			mut acc := if args.len > 1 {
				runtime.eval_expr(args[1])!
			} else {
				index = 1
				base.items[0]
			}
			for index < base.items.len {
				acc = runtime.call_array_reduce_callback(callback, acc, base.items[index], index,
					array_arg)!
				index++
			}
			return acc
		}
		'reduceRight' {
			if base.items.len == 0 && args.len > 1 {
				_ := runtime.array_callback(args)!
				return runtime.eval_expr(args[1])!
			}
			return runtime.array_reduce_right(base, args)!
		}
		'toReversed' {
			mut items := base.items.clone()
			for left := 0; left < items.len / 2; left++ {
				right := items.len - 1 - left
				tmp := items[left]
				items[left] = items[right]
				items[right] = tmp
			}
			return array_value(items)
		}
		'toSpliced' {
			return runtime.array_to_spliced(base, args)!
		}
		'with' {
			if args.len < 2 {
				return error('array with requires index and value')
			}
			index := relative_index(int(runtime.eval_expr(args[0])!.number), base.items.len)
			if index < 0 || index >= base.items.len {
				return error('array with index out of range')
			}
			mut items := base.items.clone()
			items[index] = runtime.eval_expr(args[1])!
			return array_value(items)
		}
		'includes' {
			return runtime.array_includes(base, args)!
		}
		'indexOf' {
			return runtime.array_index_of(base, args)!
		}
		'lastIndexOf' {
			return runtime.array_last_index_of(base, args)!
		}
		'copyWithin' {
			return runtime.array_copy_within(target, base, args)!
		}
		'keys' {
			return array_index_keys(base.items.len)
		}
		'values' {
			return array_value(base.items)
		}
		'entries' {
			return array_index_entries(base.items)
		}
		else {
			if is_object_prototype_builtin(target.value) {
				return runtime.call_object_prototype_member(target.value, base, args)
			}
			return error('unsupported Array.prototype.${target.value}')
		}
	}
}

fn array_member_prefers_builtin(name string, method Value) bool {
	return is_object_prototype_native(method.text)
		&& name in ['push', 'pop', 'shift', 'unshift', 'concat', 'reverse', 'fill', 'sort', 'toSorted', 'join', 'at', 'slice', 'splice', 'map', 'flatMap', 'filter', 'forEach', 'some', 'every', 'find', 'findIndex', 'findLast', 'findLastIndex', 'flat', 'reduce', 'reduceRight', 'toReversed', 'toSpliced', 'with', 'includes', 'indexOf', 'lastIndexOf', 'copyWithin', 'keys', 'values', 'entries']
}

struct ArrayConcatAccumulator {
mut:
	items  []Value
	fields map[string]Value
	length int
}

fn array_concat_spreads(value Value) bool {
	spreadable := object_property_lookup(value, property_key(symbol_is_concat_spreadable_value()))
	if spreadable.kind != .undefined {
		return spreadable.truthy()
	}
	source := array_species_source(value)
	return source.kind == .array && !is_typed_array_value(source)
}

fn (mut runtime Runtime) array_concat_values(receiver Value, values []Value) !Value {
	species_error := runtime.array_species_error(receiver)
	if species_error != '' {
		return runtime.throw_type_error(species_error)
	}
	runtime.array_concat_guard_result_length(receiver, values)!
	if runtime.throwing {
		return undefined_value()
	}
	if array_concat_can_return_view(receiver, values) {
		value := values[0]
		return array_concat_view_value(value, runtime.array_concat_value_length_value(value)!)
	}
	mut acc := ArrayConcatAccumulator{}
	runtime.array_concat_append_value(mut acc, runtime.array_concat_receiver_value(receiver))!
	for value in values {
		runtime.array_concat_append_value(mut acc, value)!
	}
	return acc.array_value()
}

fn (runtime Runtime) array_concat_receiver_value(receiver Value) Value {
	return match receiver.kind {
		.number { runtime.number_object_constructor_values([receiver]) }
		.boolean { runtime.boolean_object_constructor_values([receiver]) }
		.str { runtime.string_object_constructor_values([receiver]) }
		else { receiver }
	}
}

fn (mut runtime Runtime) array_concat_result_length_value(receiver Value, values []Value) !int {
	mut length := runtime.array_concat_value_length_value(receiver)!
	for value in values {
		length += runtime.array_concat_value_length_value(value)!
	}
	return length
}

fn (mut runtime Runtime) array_concat_guard_result_length(receiver Value, values []Value) !int {
	mut length := 0.0
	length = runtime.array_concat_accumulate_length(length, receiver)!
	for value in values {
		length = runtime.array_concat_accumulate_length(length, value)!
	}
	if runtime.policy.max_array_items > 0 && length > f64(runtime.policy.max_array_items) {
		runtime.guard_array_items(runtime.policy.max_array_items + 1, 'Array.prototype.concat')!
	}
	if length > 2147483647.0 {
		return error('resource budget exceeded: Array.prototype.concat length exceeds native array capacity')
	}
	result := int(length)
	runtime.guard_array_items(result, 'Array.prototype.concat')!
	return result
}

fn (mut runtime Runtime) array_concat_accumulate_length(length f64, value Value) !f64 {
	next := runtime.array_concat_value_length_number(value)!
	if length + next > js_max_safe_integer {
		runtime.throw_type_error('Array.prototype.concat length exceeds maximum safe integer')
		return length
	}
	return length + next
}

fn (mut runtime Runtime) array_concat_value_length_value(value Value) !int {
	if !runtime.array_concat_spreads_value(value)! {
		return 1
	}
	if is_typed_array_value(value) {
		length_value := runtime.object_get_property_value(value, 'length')!
		if length_value.kind != .undefined {
			number := runtime.to_number_value(length_value)!
			if runtime.throwing {
				return 0
			}
			length := int(number)
			return if length > 0 { length } else { 0 }
		}
		return runtime.typed_array_current_length(value)
	}
	if value.kind == .array {
		return array_logical_length(value)
	}
	length_value := runtime.object_get_property_value(value, 'length')!
	number := runtime.to_number_value(length_value)!
	if runtime.throwing {
		return 0
	}
	length := int(number)
	return if length > 0 { length } else { 0 }
}

fn (mut runtime Runtime) array_concat_value_length_number(value Value) !f64 {
	if !runtime.array_concat_spreads_value(value)! {
		return 1.0
	}
	if is_typed_array_value(value) {
		length_value := runtime.object_get_property_value(value, 'length')!
		if length_value.kind != .undefined {
			number := runtime.to_number_value(length_value)!
			if runtime.throwing {
				return 0.0
			}
			return to_length_number(number)
		}
		return f64(runtime.typed_array_current_length(value))
	}
	if value.kind == .array {
		return f64(array_logical_length(value))
	}
	length_value := runtime.object_get_property_value(value, 'length')!
	number := runtime.to_number_value(length_value)!
	if runtime.throwing {
		return 0.0
	}
	return to_length_number(number)
}

fn to_length_number(number f64) f64 {
	if !is_finite_number(number) {
		return if number > 0 { js_max_safe_integer } else { 0.0 }
	}
	if number <= 0.0 {
		return 0.0
	}
	if number > js_max_safe_integer {
		return js_max_safe_integer
	}
	return math.floor(number)
}

fn array_concat_result_length(receiver Value, values []Value) int {
	mut length := array_concat_value_length(receiver)
	for value in values {
		length += array_concat_value_length(value)
	}
	return length
}

fn array_concat_value_length(value Value) int {
	if array_concat_spreads(value) {
		if is_typed_array_value(value) {
			return typed_array_concat_length(value)
		}
		if value.kind == .array {
			return array_logical_length(value)
		}
		length := int(to_number(object_property_lookup(value, 'length')))
		return if length > 0 { length } else { 0 }
	}
	return 1
}

fn array_concat_can_return_view(receiver Value, values []Value) bool {
	return receiver.kind == .array && array_logical_length(receiver) == 0 && values.len == 1
		&& is_typed_array_value(values[0]) && array_concat_spreads(values[0])
}

fn (mut runtime Runtime) array_species_error(receiver Value) string {
	if receiver.kind != .array {
		return ''
	}
	constructor := object_property_lookup(receiver, 'constructor')
	if constructor.kind !in [.object, .func, .native_func] {
		return ''
	}
	species := object_property_lookup(constructor, property_key(symbol_species_value()))
	if species.kind == .undefined || species.kind == .null {
		return ''
	}
	if !runtime.reflect_is_constructor_value(species) {
		return 'Array species constructor is not a constructor'
	}
	return ''
}

fn (mut runtime Runtime) array_concat_append_value(mut acc ArrayConcatAccumulator, value Value) ! {
	if runtime.array_concat_spreads_value(value)! {
		runtime.array_concat_append_items(mut acc, value)!
		return
	}
	acc.append_value(concat_single_value(value))
}

fn (mut runtime Runtime) array_concat_spreads_value(value Value) !bool {
	spreadable := runtime.object_get_property_value(value,
		property_key(symbol_is_concat_spreadable_value()))!
	if spreadable.kind != .undefined {
		return spreadable.truthy()
	}
	source := array_species_source(value)
	return source.kind == .array && !is_typed_array_value(source)
}

fn concat_single_value(value Value) Value {
	return value
}

fn (mut runtime Runtime) array_concat_append_items(mut acc ArrayConcatAccumulator, value Value) ! {
	if is_typed_array_value(value) {
		length := runtime.array_concat_value_length_value(value)!
		for index in 0 .. length {
			acc.append_value(runtime.typed_array_current_index_value(value, index)!)
		}
		return
	}
	if value.kind == .array {
		for index in 0 .. array_logical_length(value) {
			key := index.str()
			if runtime.array_concat_has_property(value, key) {
				item := runtime.object_get_property_value(value, key)!
				if runtime.throwing {
					return
				}
				acc.append_value(item)
			} else {
				acc.append_hole()
			}
		}
		return
	}
	length := runtime.array_concat_value_length_value(value)!
	for index in 0 .. length {
		key := index.str()
		if runtime.array_concat_has_property(value, key) {
			acc.append_value(runtime.object_get_property_value(value, key)!)
		} else {
			acc.append_hole()
		}
	}
}

fn typed_array_concat_length(value Value) int {
	length_value := object_property_lookup(value, 'length')
	if length_value.kind == .undefined {
		return array_logical_length(value)
	}
	length := int(to_number(length_value))
	if length <= 0 {
		return 0
	}
	return length
}

fn array_receiver_name(target Expr, method string) !string {
	if target.args.len == 0 || target.args[0].kind != .identifier {
		return error('array ${method} requires assignable receiver')
	}
	return target.args[0].value
}

fn (mut runtime Runtime) array_callback(args []Expr) !Value {
	if args.len == 0 {
		return runtime.throw_type_error('array callback required')
	}
	callback := runtime.eval_expr(args[0])!
	if !is_callable(callback) {
		return runtime.throw_type_error('array callback must be a function')
	}
	return callback
}

fn (mut runtime Runtime) sort_array_items(mut items []Value, comparator Value) ! {
	for index in 1 .. items.len {
		current := items[index]
		mut cursor := index - 1
		for cursor >= 0 {
			if !runtime.array_sort_should_swap(items[cursor], current, comparator)! {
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

fn (mut runtime Runtime) array_sort_should_swap(left Value, right Value, comparator Value) !bool {
	if comparator.kind == .func {
		result := runtime.call_user_function_values(comparator, [left, right], undefined_value(),
			false)!
		return result.number > 0
	}
	if left.kind == .undefined && right.kind == .undefined {
		return false
	}
	if left.kind == .undefined {
		return true
	}
	if right.kind == .undefined {
		return false
	}
	return array_sort_default_key(left) > array_sort_default_key(right)
}

fn array_sort_default_key(value Value) string {
	if value.kind == .array {
		return array_join_text(value.items, ',')
	}
	return to_js_string(value)
}

fn relative_index(index int, length int) int {
	if index < 0 {
		return length + index
	}
	return index
}

fn (mut runtime Runtime) array_to_spliced(base Value, args []Expr) !Value {
	mut start := 0
	if args.len > 0 {
		start = int(runtime.eval_expr(args[0])!.number)
	}
	actual_start := clamp_index(start, base.items.len)
	mut delete_count := base.items.len - actual_start
	if args.len > 1 {
		delete_count = clamp_delete_count(int(runtime.eval_expr(args[1])!.number),
			base.items.len - actual_start)
	}
	mut items := []Value{cap: base.items.len - delete_count + max_int(args.len - 2, 0)}
	items << base.items[..actual_start]
	if args.len > 2 {
		items << runtime.eval_argument_values(args[2..])!
	}
	tail := actual_start + delete_count
	if tail < base.items.len {
		items << base.items[tail..]
	}
	return array_value(items)
}

fn clamp_delete_count(value int, available int) int {
	if value < 0 {
		return 0
	}
	if value > available {
		return available
	}
	return value
}

fn max_int(left int, right int) int {
	if left > right {
		return left
	}
	return right
}
