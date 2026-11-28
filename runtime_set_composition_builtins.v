module vjs_core

import vnum

struct SetLikeRecord {
	items  []Value
	source Value
	has    Value
	keys   Value
	size   f64
	direct bool
}

fn is_set_composition_method(name string) bool {
	return name == 'union' || name == 'intersection' || name == 'difference'
		|| name == 'symmetricDifference' || name == 'isSubsetOf' || name == 'isSupersetOf'
		|| name == 'isDisjointFrom'
}

fn (mut runtime Runtime) call_set_composition_member(name string, base Value, args []Expr) !Value {
	return runtime.call_set_composition_value_method(name, base,
		runtime.eval_argument_values(args)!)
}

fn (mut runtime Runtime) call_set_composition_value_method(name string, base Value, values []Value) !Value {
	other := runtime.set_composition_arg_values(values)!
	if runtime.throwing {
		return undefined_value()
	}
	match name {
		'union' {
			receiver := runtime.live_identity_value(base)
			items := runtime.set_like_record_items(other)!
			if runtime.throwing {
				return undefined_value()
			}
			return runtime.collection_value_with_identity(set_value(set_union_items(receiver.items,
				items)))
		}
		'intersection' {
			receiver := runtime.live_identity_value(base)
			items := runtime.set_intersection_record_items(receiver, other)!
			return runtime.collection_value_with_identity(set_value(items))
		}
		'difference' {
			receiver := runtime.live_identity_value(base)
			items := runtime.set_difference_record_items(receiver, other)!
			return runtime.collection_value_with_identity(set_value(items))
		}
		'symmetricDifference' {
			receiver := runtime.live_identity_value(base)
			items := runtime.set_symmetric_difference_record_items(receiver, other)!
			return runtime.collection_value_with_identity(set_value(items))
		}
		'isSubsetOf' {
			receiver := runtime.live_identity_value(base)
			return bool_value(runtime.set_is_subset_record(receiver, other)!)
		}
		'isSupersetOf' {
			receiver := runtime.live_identity_value(base)
			return bool_value(runtime.set_is_superset_record(receiver, other)!)
		}
		'isDisjointFrom' {
			receiver := runtime.live_identity_value(base)
			return bool_value(runtime.set_is_disjoint_record(receiver, other)!)
		}
		else {
			return error('unsupported Set.prototype.${name}')
		}
	}
}

fn (mut runtime Runtime) set_composition_arg_values(values []Value) !SetLikeRecord {
	if values.len == 0 {
		runtime.throw_type_error('Set composition requires a set-like argument')
		return SetLikeRecord{}
	}
	other := values[0]
	if other.kind == .set && other.text == '' {
		return SetLikeRecord{
			items:  other.items.clone()
			size:   f64(other.items.len)
			direct: true
		}
	}
	if other.kind == .map && other.text == '' {
		items := map_keys(other.items).items
		return SetLikeRecord{
			items:  items
			size:   f64(items.len)
			direct: true
		}
	}
	if !set_like_record_is_object(other) {
		runtime.throw_type_error('Set composition requires a set-like object')
		return SetLikeRecord{}
	}
	size := runtime.object_get_property_value(other, 'size')!
	if runtime.throwing {
		return SetLikeRecord{}
	}
	size_number := runtime.to_number_value(size)!
	if runtime.throwing {
		return SetLikeRecord{}
	}
	if is_nan_number(size_number) {
		runtime.throw_type_error('Set-like size is NaN')
		return SetLikeRecord{}
	}
	has := runtime.object_get_property_value(other, 'has')!
	if runtime.throwing {
		return SetLikeRecord{}
	}
	if !is_callable(has) {
		runtime.throw_type_error('Set-like has is not callable')
		return SetLikeRecord{}
	}
	keys := runtime.object_get_property_value(other, 'keys')!
	if runtime.throwing {
		return SetLikeRecord{}
	}
	if !is_callable(keys) {
		runtime.throw_type_error('Set-like keys is not callable')
		return SetLikeRecord{}
	}
	return SetLikeRecord{
		source: other
		has:    has
		keys:   keys
		size:   size_number
	}
}

fn (mut runtime Runtime) set_like_record_items(record SetLikeRecord) ![]Value {
	if record.direct {
		return record.items.clone()
	}
	iterator := runtime.call_callable_value_preserving_this_update(record.keys, [], record.source)!
	if runtime.throwing {
		return []Value{}
	}
	return runtime.set_like_keys_items(iterator)
}

fn (mut runtime Runtime) set_like_record_has(record SetLikeRecord, value Value) !bool {
	if record.direct {
		return set_index(record.items, value) >= 0
	}
	result :=
		runtime.call_callable_value_preserving_this_update(record.has, [value], record.source)!
	if runtime.throwing {
		return false
	}
	return result.truthy()
}

fn (mut runtime Runtime) set_intersection_record_items(receiver Value, other SetLikeRecord) ![]Value {
	mut items := []Value{cap: runtime_collection_result_initial_capacity(receiver.items.len)}
	if f64(receiver.items.len) <= other.size {
		for item in receiver.items {
			if runtime.set_like_record_has(other, item)! {
				set_insert(mut items, item)
			}
			if runtime.throwing {
				return items
			}
		}
		return items
	}
	other_items := runtime.set_like_record_items(other)!
	if runtime.throwing {
		return items
	}
	for item in other_items {
		if set_index(receiver.items, item) >= 0 {
			set_insert(mut items, item)
		}
	}
	return items
}

fn (mut runtime Runtime) set_difference_record_items(receiver Value, other SetLikeRecord) ![]Value {
	if f64(receiver.items.len) <= other.size {
		mut items := []Value{cap: runtime_collection_result_initial_capacity(receiver.items.len)}
		for item in receiver.items {
			if !runtime.set_like_record_has(other, item)! {
				set_insert(mut items, item)
			}
			if runtime.throwing {
				return items
			}
		}
		return items
	}
	mut items := receiver.items.clone()
	other_items := runtime.set_like_record_items(other)!
	if runtime.throwing {
		return items
	}
	for item in other_items {
		index := set_index(items, item)
		if index >= 0 {
			items.delete(index)
		}
	}
	return items
}

fn (mut runtime Runtime) set_symmetric_difference_record_items(receiver Value, other SetLikeRecord) ![]Value {
	mut items := receiver.items.clone()
	other_items := runtime.set_like_record_items(other)!
	if runtime.throwing {
		return items
	}
	for item in other_items {
		live_receiver := runtime.live_identity_value(receiver)
		if set_index(live_receiver.items, item) >= 0 {
			index := set_index(items, item)
			if index >= 0 {
				items.delete(index)
			}
		} else {
			set_insert(mut items, item)
		}
	}
	return items
}

fn (mut runtime Runtime) set_is_subset_record(receiver Value, other SetLikeRecord) !bool {
	if f64(receiver.items.len) > other.size {
		return false
	}
	mut index := 0
	for {
		live_receiver := runtime.live_identity_value(receiver)
		if index >= live_receiver.items.len {
			break
		}
		if !runtime.set_like_record_has(other, live_receiver.items[index])! {
			return false
		}
		if runtime.throwing {
			return false
		}
		index++
	}
	return true
}

fn (mut runtime Runtime) set_is_superset_record(receiver Value, other SetLikeRecord) !bool {
	if f64(receiver.items.len) < other.size {
		return false
	}
	if other.direct {
		for item in other.items {
			if set_index(receiver.items, item) < 0 {
				return false
			}
		}
		return true
	}
	iterator := runtime.call_callable_value_preserving_this_update(other.keys, [], other.source)!
	if runtime.throwing {
		return false
	}
	if iterator_concat_is_object(iterator) {
		return runtime.set_iterator_values_match_receiver(iterator, receiver, true)
	}
	items := runtime.iterable_items_value(iterator)!
	if runtime.throwing {
		return false
	}
	for item in items {
		if set_index(receiver.items, item) < 0 {
			return false
		}
	}
	return true
}

fn (mut runtime Runtime) set_is_disjoint_record(receiver Value, other SetLikeRecord) !bool {
	if f64(receiver.items.len) <= other.size {
		mut index := 0
		for {
			live_receiver := runtime.live_identity_value(receiver)
			if index >= live_receiver.items.len {
				break
			}
			if runtime.set_like_record_has(other, live_receiver.items[index])! {
				return false
			}
			if runtime.throwing {
				return false
			}
			index++
		}
		return true
	}
	if other.direct {
		for item in other.items {
			if set_index(receiver.items, item) >= 0 {
				return false
			}
		}
		return true
	}
	iterator := runtime.call_callable_value_preserving_this_update(other.keys, [], other.source)!
	if runtime.throwing {
		return false
	}
	if iterator_concat_is_object(iterator) {
		return runtime.set_iterator_values_match_receiver(iterator, receiver, false)
	}
	items := runtime.iterable_items_value(iterator)!
	if runtime.throwing {
		return false
	}
	for item in items {
		if set_index(receiver.items, item) >= 0 {
			return false
		}
	}
	return true
}

fn (mut runtime Runtime) set_iterator_values_match_receiver(iterator Value, receiver Value, should_exist bool) !bool {
	mut next := runtime.object_get_property_value(iterator, 'next')!
	if runtime.throwing {
		return false
	}
	if !is_callable(next) {
		runtime.throw_type_error('iterator next method is not callable')
		return false
	}
	mut current_iterator := iterator
	for {
		runtime.last_call_function_updated = false
		runtime.last_call_function_value = undefined_value()
		result, updated_iterator := runtime.call_callable_value_with_this_result(next, [],
			current_iterator)!
		current_iterator = updated_iterator
		if runtime.last_call_function_updated {
			next = runtime.last_call_function_value
		}
		if runtime.throwing {
			return false
		}
		if result.kind != .object {
			runtime.throw_type_error('iterator next result is not an object')
			return false
		}
		runtime.last_call_function_updated = false
		runtime.last_call_function_value = undefined_value()
		done := runtime.object_get_property_value(result, 'done')!
		if runtime.throwing {
			return false
		}
		if runtime.last_call_function_updated {
			next = function_with_shared_closure_updates(next, runtime.last_call_function_value)
		}
		if done.truthy() {
			return true
		}
		runtime.last_call_function_updated = false
		runtime.last_call_function_value = undefined_value()
		value := runtime.object_get_property_value(result, 'value')!
		if runtime.throwing {
			return false
		}
		if runtime.last_call_function_updated {
			next = function_with_shared_closure_updates(next, runtime.last_call_function_value)
		}
		exists := set_index(runtime.live_identity_value(receiver).items, value) >= 0
		if exists != should_exist {
			runtime.iterator_close_record(IteratorDirectRecord{
				iterator: current_iterator
				next:     next
			})!
			return false
		}
	}
	return true
}

fn (mut runtime Runtime) set_like_keys_items(iterator Value) ![]Value {
	if iterator_concat_is_object(iterator) {
		next := runtime.object_get_property_value(iterator, 'next')!
		if runtime.throwing {
			return []Value{}
		}
		if is_callable(next) {
			return runtime.iterator_object_items_with_next(iterator, next)
		}
	}
	return runtime.iterable_items_value(iterator)
}

fn set_like_record_is_object(value Value) bool {
	return value.kind in [.object, .array, .func, .native_func, .set, .map, .promise, .proxy, .date,
		.regexp]
}

fn is_plain_set_constructor_value(value Value) bool {
	return value.kind == .func && value.text == 'Set'
}

fn set_value_with_constructor(items []Value, constructor Value) Value {
	mut result := set_value(items)
	mut hidden := result.hidden.clone()
	hidden['constructor'] = constructor
	return value_with_own_properties(result, result.fields, hidden)
}

fn constructor_extends_collection(constructor Value, name string) bool {
	parent := constructor.closure['super'] or { return false }
	if parent.kind == .func && parent.text == name {
		return true
	}
	if parent.kind == .func {
		return constructor_extends_collection(parent, name)
	}
	return false
}

fn set_union_items(left []Value, right []Value) []Value {
	mut items := []Value{cap: runtime_collection_append_capacity(left.len, right.len)}
	items << left
	for item in right {
		set_insert(mut items, item)
	}
	return items
}

fn set_intersection_items(left []Value, right []Value) []Value {
	mut items := []Value{cap: runtime_collection_result_initial_capacity(vnum.min_int(left.len,
		right.len))}
	for item in left {
		if set_index(right, item) >= 0 {
			items << item
		}
	}
	return items
}

fn set_difference_items(left []Value, right []Value) []Value {
	mut items := []Value{cap: runtime_collection_result_initial_capacity(left.len)}
	for item in left {
		if set_index(right, item) < 0 {
			items << item
		}
	}
	return items
}

fn set_symmetric_difference_items(left []Value, right []Value) []Value {
	mut items := set_difference_items(left, right)
	for item in right {
		if set_index(left, item) < 0 {
			set_insert(mut items, item)
		}
	}
	return items
}

fn set_is_subset(left []Value, right []Value) bool {
	for item in left {
		if set_index(right, item) < 0 {
			return false
		}
	}
	return true
}

fn set_is_disjoint(left []Value, right []Value) bool {
	for item in left {
		if set_index(right, item) >= 0 {
			return false
		}
	}
	return true
}
