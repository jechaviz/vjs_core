module veloscript_core

import math

fn (mut runtime Runtime) call_array_static(name string, args []Expr) !Value {
	return runtime.call_array_static_values(name, runtime.eval_argument_values(args)!)
}

fn (mut runtime Runtime) call_array_static_values(name string, values []Value) !Value {
	match name {
		'from' {
			return runtime.array_from_values(values)
		}
		'fromAsync' {
			return runtime.array_from_async_values(values)
		}
		'of' {
			return array_value(values)
		}
		'isArray' {
			if values.len == 0 {
				return bool_value(false)
			}
			return bool_value(values[0].kind == .array)
		}
		else {
			return error('unsupported Array.${name}')
		}
	}
}

fn (mut runtime Runtime) array_from_values(values []Value) !Value {
	if values.len == 0 {
		return array_value([])
	}
	items := runtime.array_from_source_items(values[0])!
	if runtime.throwing {
		return undefined_value()
	}
	runtime.guard_array_items(items.len, 'Array.from source')!
	if values.len < 2 || values[1].kind == .undefined {
		return array_value(items)
	}
	mapper := values[1]
	if mapper.kind != .func && mapper.kind != .native_func {
		return error('Array.from mapper must be callable')
	}
	this_arg := if values.len > 2 { values[2] } else { undefined_value() }
	mut mapped := []Value{cap: items.len}
	for index, item in items {
		mapped << runtime.call_callable_value(mapper, [item, number_value(index)], this_arg)!
	}
	return array_value(mapped)
}

fn (mut runtime Runtime) array_from_async_values(values []Value) !Value {
	slot := runtime.add_pending_promise_slot()
	result := runtime.array_from_async_collect(values) or {
		runtime.settle_promise(slot, error_object_value('TypeError', string_value(err.msg())), true)!
		return promise_value(slot)
	}
	if runtime.throwing {
		thrown := runtime.throw_value
		runtime.throwing = false
		runtime.throw_value = undefined_value()
		runtime.settle_promise(slot, thrown, true)!
		return promise_value(slot)
	}
	runtime.settle_promise(slot, result, false)!
	return promise_value(slot)
}

fn (mut runtime Runtime) array_from_async_collect(values []Value) !Value {
	if values.len == 0 {
		return array_value([])
	}
	items := runtime.array_from_source_items(values[0])!
	if runtime.throwing {
		return array_value([])
	}
	runtime.guard_array_items(items.len, 'Array.fromAsync source')!
	has_mapper := values.len > 1 && values[1].kind != .undefined
	mapper := if has_mapper { values[1] } else { undefined_value() }
	if has_mapper && !is_callable(mapper) {
		return error('Array.fromAsync mapper must be callable')
	}
	this_arg := if values.len > 2 { values[2] } else { undefined_value() }
	mut out := []Value{cap: items.len}
	for index, item in items {
		awaited := runtime.await_value(item)!
		if runtime.throwing {
			return array_value([])
		}
		mapped := if has_mapper {
			runtime.call_callable_value(mapper, [awaited, number_value(index)], this_arg)!
		} else {
			awaited
		}
		if runtime.throwing {
			return array_value([])
		}
		value := runtime.await_value(mapped)!
		if runtime.throwing {
			return array_value([])
		}
		out << value
	}
	return array_value(out)
}

fn (mut runtime Runtime) array_from_source_items(source Value) ![]Value {
	if is_array_like_source(source) {
		iterator_method := object_property_lookup(source, property_key(symbol_iterator_value()))
		if !iterator_method.is_nullish() {
			if !is_callable(iterator_method) {
				runtime.throw_type_error('Array.from @@iterator method is not callable')
				return []
			}
			iterator := runtime.call_callable_value(iterator_method, [], source)!
			if runtime.throwing {
				return []
			}
			if iterator.kind != .object {
				runtime.throw_type_error('Array.from iterator must be an object')
				return []
			}
			return runtime.iterator_object_items(iterator)!
		}
	}
	items := runtime.iterable_items_value(source) or {
		if is_array_like_source(source) {
			return runtime.array_like_items(source)!
		}
		return err
	}
	return items
}

fn is_array_like_source(source Value) bool {
	return source.kind == .object || source.kind == .proxy || source.kind == .func
		|| source.kind == .native_func
}

fn array_like_items(source Value) []Value {
	length := array_like_length(source)
	mut items := []Value{cap: length}
	for index in 0 .. length {
		items << object_property_value(source, index.str())
	}
	return items
}

fn (mut runtime Runtime) array_like_items(source Value) ![]Value {
	length := array_like_length(source)
	runtime.guard_array_items(length, 'array-like materialization')!
	return array_like_items(source)
}

fn array_like_length(source Value) int {
	number := to_number(object_property_value(source, 'length'))
	if is_nan_number(number) || number <= 0 || !is_finite_number(number) {
		return 0
	}
	return int(math.trunc(number))
}

fn array_argument_list_items(source Value) ![]Value {
	if source.kind == .array {
		return source.items.clone()
	}
	if is_array_like_source(source) {
		return array_like_items(source)
	}
	return error('argumentsList must be array-like')
}

fn array_constructor_values(values []Value) Value {
	if values.len == 1 && values[0].kind == .number && is_array_length(values[0].number) {
		mut items := []Value{cap: int(values[0].number)}
		for _ in 0 .. int(values[0].number) {
			items << undefined_value()
		}
		return array_value(items)
	}
	return array_value(values)
}

fn (mut runtime Runtime) array_constructor_values(values []Value) !Value {
	if values.len == 1 && values[0].kind == .number && is_array_length(values[0].number) {
		runtime.guard_array_items(int(values[0].number), 'Array constructor')!
	}
	return array_constructor_values(values)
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
			mut items := base.items.clone()
			for value in runtime.eval_argument_values(args)! {
				if array_concat_spreads(value) {
					items << array_concat_items(value)
				} else {
					items << value
				}
			}
			return array_value(items)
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
			receiver := array_receiver_name(target, 'fill')!
			value := if args.len > 0 { runtime.eval_expr(args[0])! } else { undefined_value() }
			start := if args.len > 1 { int(runtime.eval_expr(args[1])!.number) } else { 0 }
			end := if args.len > 2 {
				int(runtime.eval_expr(args[2])!.number)
			} else {
				base.items.len
			}
			from := clamp_index(start, base.items.len)
			to := clamp_index(end, base.items.len)
			mut items := base.items.clone()
			for index in from .. to {
				items[index] = value
			}
			result := array_value(items)
			runtime.assign_name(receiver, result)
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
			return string_value(array_join_text(base.items, sep))
		}
		'toString' {
			if base.text == 'Arguments' {
				return string_value('[object Arguments]')
			}
			return string_value(array_join_text(base.items, ','))
		}
		'toLocaleString' {
			return string_value(runtime.array_to_locale_string(base.items)!)
		}
		'at' {
			index := if args.len > 0 { int(runtime.eval_expr(args[0])!.number) } else { 0 }
			real_index := relative_index(index, base.items.len)
			if real_index < 0 || real_index >= base.items.len {
				return undefined_value()
			}
			return base.items[real_index]
		}
		'slice' {
			start := if args.len > 0 { int(runtime.eval_expr(args[0])!.number) } else { 0 }
			end := if args.len > 1 {
				int(runtime.eval_expr(args[1])!.number)
			} else {
				base.items.len
			}
			from := clamp_index(start, base.items.len)
			to := clamp_index(end, base.items.len)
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
			return error('unsupported Array.prototype.${target.value}')
		}
	}
}

fn array_concat_spreads(value Value) bool {
	spreadable := object_property_lookup(value, property_key(symbol_is_concat_spreadable_value()))
	if spreadable.kind != .undefined {
		return spreadable.truthy()
	}
	return value.kind == .array
}

fn array_concat_items(value Value) []Value {
	if value.kind == .array {
		return value.items.clone()
	}
	length := int(to_number(object_property_lookup(value, 'length')))
	if length <= 0 {
		return []
	}
	mut items := []Value{cap: length}
	for index in 0 .. length {
		items << object_property_value(value, index.str())
	}
	return items
}

fn array_receiver_name(target Expr, method string) !string {
	if target.args.len == 0 || target.args[0].kind != .identifier {
		return error('array ${method} requires assignable receiver')
	}
	return target.args[0].value
}

fn (mut runtime Runtime) array_callback(args []Expr) !Value {
	if args.len == 0 {
		return error('array callback required')
	}
	callback := runtime.eval_expr(args[0])!
	if !is_callable(callback) {
		return error('array callback must be a function')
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
