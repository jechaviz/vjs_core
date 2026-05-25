module veloscript_core

const symbol_iterator_key = 'iterator'
const symbol_async_iterator_key = 'asyncIterator'
const symbol_has_instance_key = 'hasInstance'
const symbol_is_concat_spreadable_key = 'isConcatSpreadable'
const symbol_match_key = 'match'
const symbol_match_all_key = 'matchAll'
const symbol_replace_key = 'replace'
const symbol_search_key = 'search'
const symbol_split_key = 'split'
const symbol_species_key = 'species'
const symbol_to_primitive_key = 'toPrimitive'
const symbol_to_string_tag_key = 'toStringTag'
const symbol_unscopables_key = 'unscopables'
const symbol_dispose_key = 'dispose'
const symbol_async_dispose_key = 'asyncDispose'
const symbol_property_prefix = '__veloscript_symbol__:'
const iterator_factory_native = '__veloscript_iterator_factory__'
const iterator_next_native = '__veloscript_iterator_next__'
const iterator_identity_native = '__veloscript_iterator_identity__'
const iterator_map_native = '__veloscript_iterator_map__'
const iterator_filter_native = '__veloscript_iterator_filter__'
const iterator_take_native = '__veloscript_iterator_take__'
const iterator_drop_native = '__veloscript_iterator_drop__'
const iterator_flat_map_native = '__veloscript_iterator_flat_map__'
const iterator_some_native = '__veloscript_iterator_some__'
const iterator_every_native = '__veloscript_iterator_every__'
const iterator_find_native = '__veloscript_iterator_find__'
const iterator_reduce_native = '__veloscript_iterator_reduce__'
const iterator_for_each_native = '__veloscript_iterator_for_each__'
const iterator_to_array_native = '__veloscript_iterator_to_array__'
const iterator_detachment_sensitive_key = '__veloscript_iterator_detachment_sensitive__'
const iterator_slot_key = '__veloscript_iterator_slot__'

struct IteratorFactorySlot {
	items      []Value
	source_ref string
}

struct IteratorSlot {
mut:
	items                []Value
	index                int
	done                 bool
	source_ref           string
	detach_epoch         int
	detachment_sensitive bool
}

fn symbol_iterator_value() Value {
	return symbol_value(symbol_iterator_key)
}

fn symbol_async_iterator_value() Value {
	return symbol_value(symbol_async_iterator_key)
}

fn symbol_has_instance_value() Value {
	return symbol_value(symbol_has_instance_key)
}

fn symbol_is_concat_spreadable_value() Value {
	return symbol_value(symbol_is_concat_spreadable_key)
}

fn symbol_match_value() Value {
	return symbol_value(symbol_match_key)
}

fn symbol_match_all_value() Value {
	return symbol_value(symbol_match_all_key)
}

fn symbol_replace_value() Value {
	return symbol_value(symbol_replace_key)
}

fn symbol_search_value() Value {
	return symbol_value(symbol_search_key)
}

fn symbol_split_value() Value {
	return symbol_value(symbol_split_key)
}

fn symbol_species_value() Value {
	return symbol_value(symbol_species_key)
}

fn symbol_to_primitive_value() Value {
	return symbol_value(symbol_to_primitive_key)
}

fn symbol_to_string_tag_value() Value {
	return symbol_value(symbol_to_string_tag_key)
}

fn symbol_unscopables_value() Value {
	return symbol_value(symbol_unscopables_key)
}

fn symbol_dispose_value() Value {
	return symbol_value(symbol_dispose_key)
}

fn symbol_async_dispose_value() Value {
	return symbol_value(symbol_async_dispose_key)
}

fn builtin_iterator_constructor() Value {
	return global_native_function('Iterator').with_hidden_static_methods({
		'from': static_native_function('Iterator', 'from')
	})
}

fn (mut runtime Runtime) call_iterator_static_values(name string, values []Value) !Value {
	return match name {
		'from' { runtime.iterator_from_values(values) }
		else { error('unsupported Iterator.${name}') }
	}
}

fn (mut runtime Runtime) iterator_from_values(values []Value) !Value {
	if values.len == 0 {
		return error('Iterator.from requires a source')
	}
	return runtime.iterator_object_from_items(runtime.iterator_source_items(values[0])!)
}

fn (mut runtime Runtime) symbol_constructor_values(values []Value) Value {
	description := if values.len > 0 { values[0].display() } else { '' }
	runtime.symbol_counter++
	return symbol_value('user:${runtime.symbol_counter}:${description}')
}

fn call_symbol_static_values(name string, values []Value) !Value {
	value := if values.len > 0 { values[0] } else { undefined_value() }
	return match name {
		'for' { symbol_value('registry:${value.display()}') }
		'keyFor' { symbol_registry_key(value) }
		else { error('unsupported Symbol.${name}') }
	}
}

fn symbol_registry_key(value Value) Value {
	if value.kind == .symbol && value.text.starts_with('registry:') {
		return string_value(value.text.all_after('registry:'))
	}
	return undefined_value()
}

fn is_symbol_iterator_key(value Value) bool {
	return value.kind == .symbol && value.text == symbol_iterator_key
}

fn is_symbol_split_key(value Value) bool {
	return value.kind == .symbol && value.text == symbol_split_key
}

fn property_key(value Value) string {
	if value.kind == .symbol {
		return '${symbol_property_prefix}${value.text}'
	}
	if key := boolean_object_property_key(value) {
		return key
	}
	if key := number_object_property_key(value) {
		return key
	}
	if key := string_object_property_key(value) {
		return key
	}
	return value.display()
}

fn is_symbol_property_key(key string) bool {
	return key.starts_with(symbol_property_prefix)
}

fn symbol_from_property_key(key string) Value {
	return symbol_value(key.all_after(symbol_property_prefix))
}

fn string_iterator_items(text string) []Value {
	mut items := []Value{cap: text.len}
	for index in 0 .. text.len {
		items << string_value(text[index].ascii_str())
	}
	return items
}

fn (mut runtime Runtime) iterator_factory_value(items []Value) Value {
	return runtime.iterator_factory_value_with_ref(items, '')
}

fn (mut runtime Runtime) iterator_factory_value_with_ref(items []Value, source_ref string) Value {
	slot := runtime.iterator_factory_slots.len
	runtime.iterator_factory_slots << IteratorFactorySlot{
		items:      items.clone()
		source_ref: source_ref
	}
	return native_function_value(iterator_factory_native, slot)
}

fn is_iterator_native_function(func Value) bool {
	return func.kind == .native_func && (func.text == iterator_factory_native
		|| func.text == iterator_next_native || func.text == iterator_identity_native
		|| func.text == iterator_map_native || func.text == iterator_filter_native
		|| func.text == iterator_take_native || func.text == iterator_drop_native
		|| func.text == iterator_flat_map_native || func.text == iterator_some_native
		|| func.text == iterator_every_native || func.text == iterator_find_native
		|| func.text == iterator_reduce_native
		|| func.text == iterator_for_each_native
		|| func.text == iterator_to_array_native)
}

fn (mut runtime Runtime) call_iterator_native_function_values(func Value, args []Value) !Value {
	if func.text == iterator_factory_native {
		return runtime.call_iterator_factory(func)
	}
	if func.text == iterator_next_native {
		return runtime.call_iterator_next(func)
	}
	if func.text == iterator_identity_native {
		runtime.validate_iterator_slot(int(func.number))!
		return runtime.iterator_object(int(func.number))
	}
	if func.text == iterator_map_native {
		return runtime.call_iterator_map(func, args)
	}
	if func.text == iterator_filter_native {
		return runtime.call_iterator_filter(func, args)
	}
	if func.text == iterator_take_native {
		return runtime.call_iterator_take(func, args)
	}
	if func.text == iterator_drop_native {
		return runtime.call_iterator_drop(func, args)
	}
	if func.text == iterator_flat_map_native {
		return runtime.call_iterator_flat_map(func, args)
	}
	if func.text == iterator_some_native {
		return runtime.call_iterator_some(func, args)
	}
	if func.text == iterator_every_native {
		return runtime.call_iterator_every(func, args)
	}
	if func.text == iterator_find_native {
		return runtime.call_iterator_find(func, args)
	}
	if func.text == iterator_reduce_native {
		return runtime.call_iterator_reduce(func, args)
	}
	if func.text == iterator_for_each_native {
		return runtime.call_iterator_for_each(func, args)
	}
	if func.text == iterator_to_array_native {
		return runtime.call_iterator_to_array(func)
	}
	return error('unsupported iterator native function ${func.text}')
}

fn (mut runtime Runtime) call_iterator_factory(func Value) !Value {
	slot := int(func.number)
	if slot < 0 || slot >= runtime.iterator_factory_slots.len {
		return error('invalid iterator factory slot')
	}
	factory := runtime.iterator_factory_slots[slot]
	return runtime.iterator_object_from_items_with_ref(factory.items, factory.source_ref)
}

fn (mut runtime Runtime) iterator_object_from_items(items []Value) Value {
	return runtime.iterator_object_from_items_with_ref(items, '')
}

fn (mut runtime Runtime) iterator_object_from_items_with_ref(items []Value, source_ref string) Value {
	return runtime.iterator_object_from_items_with_ref_and_detach(items, source_ref, false)
}

fn (mut runtime Runtime) iterator_object_from_items_with_detach(items []Value, detachment_sensitive bool) Value {
	return runtime.iterator_object_from_items_with_ref_and_detach(items, '', detachment_sensitive)
}

fn (mut runtime Runtime) iterator_object_from_items_with_ref_and_detach(items []Value, source_ref string, detachment_sensitive bool) Value {
	slot := runtime.iterator_slots.len
	runtime.iterator_slots << IteratorSlot{
		items:                items.clone()
		source_ref:           source_ref
		detach_epoch:         runtime.array_buffer_detach_epoch
		detachment_sensitive: detachment_sensitive
	}
	return runtime.iterator_object(slot)
}

fn (mut runtime Runtime) iterator_object(slot int) Value {
	mut hidden := iterator_prototype_hidden(slot)
	hidden[iterator_slot_key] = number_value(slot)
	if runtime.iterator_slots[slot].detachment_sensitive {
		hidden[iterator_detachment_sensitive_key] = bool_value(true)
	}
	prototype := object_value_with_hidden({}, hidden, 'Array Iterator')
	return object_value_with_prototype({}, hidden, prototype, 'Iterator')
}

fn iterator_detachment_sensitive(iterator Value) bool {
	return object_property_lookup(iterator, iterator_detachment_sensitive_key).truthy()
}

fn iterator_prototype_hidden(slot int) map[string]Value {
	mut hidden := {
		'drop':    iterator_prototype_method(iterator_drop_native, slot, 'drop', 1)
		'every':   iterator_prototype_method(iterator_every_native, slot, 'every', 1)
		'filter':  iterator_prototype_method(iterator_filter_native, slot, 'filter', 1)
		'find':    iterator_prototype_method(iterator_find_native, slot, 'find', 1)
		'flatMap': iterator_prototype_method(iterator_flat_map_native, slot, 'flatMap', 1)
		'forEach': iterator_prototype_method(iterator_for_each_native, slot, 'forEach', 1)
		'map':     iterator_prototype_method(iterator_map_native, slot, 'map', 1)
		'next':    iterator_prototype_method(iterator_next_native, slot, 'next', 0)
		'reduce':  iterator_prototype_method(iterator_reduce_native, slot, 'reduce', 1)
		'some':    iterator_prototype_method(iterator_some_native, slot, 'some', 1)
		'take':    iterator_prototype_method(iterator_take_native, slot, 'take', 1)
		'toArray': iterator_prototype_method(iterator_to_array_native, slot, 'toArray', 0)
	}
	hidden[property_key(symbol_iterator_value())] = iterator_prototype_method(iterator_identity_native,
		slot, '[Symbol.iterator]', 0)
	tag_key := property_key(symbol_to_string_tag_value())
	hidden[tag_key] = string_value('Array Iterator')
	hidden[descriptor_writable_key(tag_key)] = bool_value(false)
	return hidden
}

fn iterator_prototype_method(native_name string, slot int, name string, length int) Value {
	return function_with_metadata(native_function_value(native_name, slot), name, length)
}

fn (mut runtime Runtime) iterator_object_items(iterator Value) ![]Value {
	next := runtime.object_get_property_value(iterator, 'next')!
	if runtime.throwing {
		return []
	}
	if !is_callable(next) {
		runtime.throw_type_error('iterator next method is not callable')
		return []
	}
	mut items := []Value{}
	for {
		result := runtime.call_callable_value(next, [], iterator)!
		if runtime.throwing {
			return items
		}
		if result.kind != .object {
			runtime.throw_type_error('iterator next result is not an object')
			return items
		}
		done := runtime.object_get_property_value(result, 'done')!
		if runtime.throwing {
			return items
		}
		if done.truthy() {
			break
		}
		value := runtime.object_get_property_value(result, 'value')!
		if runtime.throwing {
			return items
		}
		items << value
	}
	return items
}

fn (mut runtime Runtime) call_iterator_next(func Value) !Value {
	slot := int(func.number)
	return runtime.call_iterator_next_slot(slot)
}

fn (mut runtime Runtime) call_iterator_next_with_receiver(func Value, receiver Value) !Value {
	slot_value := receiver.hidden[iterator_slot_key] or {
		return runtime.throw_type_error('Iterator.prototype.next receiver is not an iterator')
	}
	if slot_value.kind != .number || int(slot_value.number) != int(func.number) {
		return runtime.throw_type_error('Iterator.prototype.next receiver is not an iterator')
	}
	return runtime.call_iterator_next_slot(int(slot_value.number))
}

fn (mut runtime Runtime) call_iterator_next_slot(slot int) !Value {
	runtime.validate_iterator_slot(slot)!
	if runtime.iterator_slots[slot].done {
		return iterator_result(undefined_value(), true)
	}
	items := runtime.iterator_slot_items(slot)
	if runtime.iterator_slots[slot].index >= items.len {
		runtime.iterator_slots[slot].done = true
		return iterator_result(undefined_value(), true)
	}
	index := runtime.iterator_slots[slot].index
	value := items[index]
	runtime.iterator_slots[slot].index++
	return iterator_result(value, false)
}

fn (mut runtime Runtime) call_iterator_map(func Value, values []Value) !Value {
	if values.len == 0 || !is_callable(values[0]) {
		return error('Iterator.prototype.map callback must be a function')
	}
	items := runtime.iterator_remaining_items(int(func.number))!
	mut mapped := []Value{cap: items.len}
	for index, item in items {
		mapped << runtime.call_callable_value(values[0], [item, number_value(index)],
			undefined_value())!
	}
	return runtime.iterator_object_from_items(mapped)
}

fn (mut runtime Runtime) call_iterator_filter(func Value, values []Value) !Value {
	if values.len == 0 || !is_callable(values[0]) {
		return error('Iterator.prototype.filter callback must be a function')
	}
	items := runtime.iterator_remaining_items(int(func.number))!
	mut filtered := []Value{}
	for index, item in items {
		keep := runtime.call_callable_value(values[0], [item, number_value(index)],
			undefined_value())!
		if keep.truthy() {
			filtered << item
		}
	}
	return runtime.iterator_object_from_items(filtered)
}

fn (mut runtime Runtime) call_iterator_take(func Value, values []Value) !Value {
	count := if values.len > 0 { int(to_number(values[0])) } else { 0 }
	items := runtime.iterator_remaining_items(int(func.number))!
	limit := if count < 0 {
		0
	} else if count > items.len {
		items.len
	} else {
		count
	}
	return runtime.iterator_object_from_items(items[..limit])
}

fn (mut runtime Runtime) call_iterator_drop(func Value, values []Value) !Value {
	count := if values.len > 0 { int(to_number(values[0])) } else { 0 }
	items := runtime.iterator_remaining_items(int(func.number))!
	from := if count < 0 {
		0
	} else if count > items.len {
		items.len
	} else {
		count
	}
	return runtime.iterator_object_from_items(items[from..])
}

fn (mut runtime Runtime) call_iterator_flat_map(func Value, values []Value) !Value {
	if values.len == 0 || !is_callable(values[0]) {
		return error('Iterator.prototype.flatMap callback must be a function')
	}
	items := runtime.iterator_remaining_items(int(func.number))!
	mut flattened := []Value{}
	for index, item in items {
		mapped := runtime.call_callable_value(values[0], [item, number_value(index)],
			undefined_value())!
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
		if runtime.call_callable_value(values[0], [item, number_value(index)], undefined_value())!.truthy() {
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
		if !runtime.call_callable_value(values[0], [item, number_value(index)], undefined_value())!.truthy() {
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
		if runtime.call_callable_value(values[0], [item, number_value(index)], undefined_value())!.truthy() {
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
		acc = runtime.call_callable_value(values[0], [acc, items[index], number_value(index)],
			undefined_value())!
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
		runtime.call_callable_value(values[0], [item, number_value(index)], undefined_value())!
	}
	return undefined_value()
}

fn (mut runtime Runtime) call_iterator_to_array(func Value) !Value {
	return array_value(runtime.iterator_remaining_items(int(func.number))!)
}

fn (mut runtime Runtime) iterator_remaining_items(slot int) ![]Value {
	runtime.validate_iterator_slot(slot)!
	start := runtime.iterator_slots[slot].index
	items := runtime.iterator_slot_items(slot)
	remaining := items[start..].clone()
	runtime.iterator_slots[slot].index = items.len
	runtime.iterator_slots[slot].done = true
	return remaining
}

fn (runtime Runtime) iterator_slot_items(slot int) []Value {
	source_ref := runtime.iterator_slots[slot].source_ref
	if source_ref != '' {
		if source := runtime.lookup(source_ref) {
			if source.kind == .array {
				return source.items
			}
		}
	}
	return runtime.iterator_slots[slot].items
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
	return object_value({
		'done':  bool_value(done)
		'value': value
	})
}
