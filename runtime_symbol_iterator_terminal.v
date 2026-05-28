module veloscript_core

fn (mut runtime Runtime) call_iterator_flat_map(func Value, values []Value) !Value {
	if values.len == 0 || !is_callable(values[0]) {
		return error('Iterator.prototype.flatMap callback must be a function')
	}
	items := runtime.iterator_remaining_items(int(func.number))!
	mut flattened := []Value{}
	for index, item in items {
		mapped := runtime.call_callable_value_preserving_this_update(values[0], [
			item,
			number_value(index),
		], undefined_value())!
		flattened << iterable_items(mapped)!
	}
	return runtime.iterator_object_from_items(flattened)
}

fn (mut runtime Runtime) call_iterator_some(func Value, values []Value) !Value {
	if values.len == 0 || !is_callable(values[0]) {
		return error('Iterator.prototype.some callback must be a function')
	}
	items := runtime.iterator_remaining_items(int(func.number))!
	for index, item in items {
		if runtime.call_callable_value_preserving_this_update(values[0], [
			item,
			number_value(index),
		], undefined_value())!.truthy()
		{
			return bool_value(true)
		}
	}
	return bool_value(false)
}

fn (mut runtime Runtime) call_iterator_every(func Value, values []Value) !Value {
	if values.len == 0 || !is_callable(values[0]) {
		return error('Iterator.prototype.every callback must be a function')
	}
	items := runtime.iterator_remaining_items(int(func.number))!
	for index, item in items {
		if !runtime.call_callable_value_preserving_this_update(values[0], [
			item,
			number_value(index),
		], undefined_value())!.truthy() {
			return bool_value(false)
		}
	}
	return bool_value(true)
}

fn (mut runtime Runtime) call_iterator_find(func Value, values []Value) !Value {
	if values.len == 0 || !is_callable(values[0]) {
		return error('Iterator.prototype.find callback must be a function')
	}
	items := runtime.iterator_remaining_items(int(func.number))!
	for index, item in items {
		if runtime.call_callable_value_preserving_this_update(values[0], [
			item,
			number_value(index),
		], undefined_value())!.truthy()
		{
			return item
		}
	}
	return undefined_value()
}

fn (mut runtime Runtime) call_iterator_reduce(func Value, values []Value) !Value {
	if values.len == 0 || !is_callable(values[0]) {
		return error('Iterator.prototype.reduce callback must be a function')
	}
	items := runtime.iterator_remaining_items(int(func.number))!
	if items.len == 0 && values.len < 2 {
		return error('Iterator.prototype.reduce of empty iterator with no initial value')
	}
	mut index := 0
	mut acc := if values.len > 1 {
		values[1]
	} else {
		index = 1
		items[0]
	}
	for index < items.len {
		acc = runtime.call_callable_value_preserving_this_update(values[0], [
			acc,
			items[index],
			number_value(index),
		], undefined_value())!
		index++
	}
	return acc
}

fn (mut runtime Runtime) call_iterator_for_each(func Value, values []Value) !Value {
	if values.len == 0 || !is_callable(values[0]) {
		return error('Iterator.prototype.forEach callback must be a function')
	}
	items := runtime.iterator_remaining_items(int(func.number))!
	for index, item in items {
		runtime.call_callable_value_preserving_this_update(values[0], [
			item,
			number_value(index),
		], undefined_value())!
	}
	return undefined_value()
}

fn (mut runtime Runtime) call_iterator_to_array(func Value) !Value {
	return array_value(runtime.iterator_remaining_items(int(func.number))!)
}

fn (mut runtime Runtime) iterator_remaining_items(slot int) ![]Value {
	runtime.validate_iterator_slot(slot)!
	if runtime.iterator_slots[slot].is_concat {
		return runtime.concat_iterator_remaining_items(slot)
	}
	if runtime.iterator_slots[slot].is_zip {
		return runtime.zip_iterator_remaining_items(slot)
	}
	if runtime.iterator_slots[slot].is_map {
		return runtime.map_iterator_remaining_items(slot)
	}
	if runtime.iterator_slots[slot].is_filter {
		return runtime.filter_iterator_remaining_items(slot)
	}
	if runtime.iterator_slots[slot].is_take {
		return runtime.take_iterator_remaining_items(slot)
	}
	if runtime.iterator_slots[slot].is_drop {
		return runtime.drop_iterator_remaining_items(slot)
	}
	if runtime.iterator_slots[slot].is_direct {
		return runtime.direct_iterator_remaining_items(slot)
	}
	start := runtime.iterator_slots[slot].index
	items := runtime.iterator_slot_items(slot)!
	item_kind := runtime.iterator_slots[slot].item_kind
	mut remaining := []Value{cap: items.len - start}
	for index in start .. items.len {
		remaining << iterator_slot_value(item_kind, index, items[index])
	}
	runtime.iterator_slots[slot].index = items.len
	runtime.iterator_slots[slot].done = true
	return remaining
}

fn (mut runtime Runtime) iterator_slot_items(slot int) ![]Value {
	source := runtime.iterator_slots[slot].source
	if is_typed_array_value(source) {
		return runtime.typed_array_current_items(source)
	}
	source_ref := runtime.iterator_slots[slot].source_ref
	if source_ref != '' {
		if ref_source := runtime.lookup(source_ref) {
			if ref_source.kind == .array {
				return ref_source.items
			}
		}
	}
	return runtime.iterator_slots[slot].items
}

fn (mut runtime Runtime) direct_iterator_remaining_items(slot int) ![]Value {
	mut items := []Value{}
	for {
		step := runtime.direct_iterator_next_step_slot(slot)!
		if runtime.throwing || step.done {
			return items
		}
		items << step.value
	}
	return items
}

fn (runtime Runtime) validate_iterator_slot(slot int) ! {
	if slot < 0 || slot >= runtime.iterator_slots.len {
		return error('invalid iterator slot')
	}
}

fn (mut runtime Runtime) iterator_source_items(source Value) ![]Value {
	if source.kind == .object {
		next := object_property_lookup(source, 'next')
		if next.kind == .native_func {
			return runtime.collect_iterator_next_values(next)
		}
	}
	return iterable_items(source)
}

fn (mut runtime Runtime) collect_iterator_next_values(next Value) ![]Value {
	mut items := []Value{}
	for {
		result := runtime.call_native_function_values(next, [])!
		done := object_property_lookup(result, 'done').truthy()
		if done {
			return items
		}
		items << object_property_lookup(result, 'value')
	}
	return items
}

fn iterator_result(value Value, done bool) Value {
	return Value{
		kind:      .object
		fields:    {
			'value': value
			'done':  bool_value(done)
		}
		hidden:    {
			property_order_storage_key:   string_value('value|done')
			object_prototype_storage_key: builtin_object_prototype_reference()
		}
		has_proto: true
	}
}
