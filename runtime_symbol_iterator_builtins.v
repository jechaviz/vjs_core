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
const iterator_return_native = '__veloscript_iterator_return__'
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

struct IteratorNextStep {
	value Value
	done  bool
}

struct IteratorConcatIterable {
	iterable    Value
	open_method Value
}

struct IteratorSlot {
mut:
	items                   []Value
	index                   int
	done                    bool
	item_kind               string
	source                  Value
	source_ref              string
	detach_epoch            int
	detachment_sensitive    bool
	is_direct               bool
	direct_iterator         Value
	direct_next             Value
	is_concat               bool
	concat_iterables        []IteratorConcatIterable
	concat_index            int
	concat_current          Value
	concat_current_next     Value
	concat_active           bool
	concat_started          bool
	concat_executing        bool
	is_zip                  bool
	zip_keyed               bool
	zip_mode                string
	zip_entries             []IteratorZipEntry
	zip_executing           bool
	zip_started             bool
	is_map                  bool
	map_executing           bool
	map_callback            Value
	map_index               int
	is_filter               bool
	filter_executing        bool
	filter_callback         Value
	filter_index            int
	is_take                 bool
	take_executing          bool
	take_remaining          f64
	is_drop                 bool
	drop_executing          bool
	drop_remaining          f64
	is_flat_map             bool
	flat_map_executing      bool
	flat_map_callback       Value
	flat_map_index          int
	flat_map_inner_active   bool
	flat_map_inner_iterator Value
	flat_map_inner_next     Value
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
	if value.kind == .number {
		return trim_number(value.number)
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
	return runtime.iterator_object_from_items_with_ref_kind_and_detach(items, source_ref, '',
		detachment_sensitive)
}

fn (mut runtime Runtime) iterator_object_from_items_with_ref_and_kind(items []Value, source_ref string, item_kind string) Value {
	return runtime.iterator_object_from_items_with_ref_kind_and_detach(items, source_ref,
		item_kind, false)
}

fn (mut runtime Runtime) iterator_object_from_source_with_kind(source Value, item_kind string, detachment_sensitive bool) Value {
	return runtime.iterator_object_from_source_items_ref_kind_and_detach(source, [], '', item_kind,
		detachment_sensitive)
}

fn (mut runtime Runtime) iterator_object_from_items_with_ref_kind_and_detach(items []Value, source_ref string, item_kind string, detachment_sensitive bool) Value {
	return runtime.iterator_object_from_source_items_ref_kind_and_detach(undefined_value(), items,
		source_ref, item_kind, detachment_sensitive)
}

fn (mut runtime Runtime) iterator_object_from_source_items_ref_kind_and_detach(source Value, items []Value, source_ref string, item_kind string, detachment_sensitive bool) Value {
	slot := runtime.iterator_slots.len
	runtime.iterator_slots << IteratorSlot{
		items:                items.clone()
		item_kind:            item_kind
		source:               source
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
	if runtime.iterator_slots[slot].is_direct || runtime.iterator_slots[slot].is_concat
		|| runtime.iterator_slots[slot].is_zip || runtime.iterator_slots[slot].is_map
		|| runtime.iterator_slots[slot].is_filter || runtime.iterator_slots[slot].is_take
		|| runtime.iterator_slots[slot].is_drop || runtime.iterator_slots[slot].is_flat_map {
		hidden['return'] = iterator_prototype_method(iterator_return_native, slot, 'return', 0)
		hidden[property_key(symbol_to_string_tag_value())] = string_value('Iterator Helper')
	}
	prototype := if runtime.iterator_slots[slot].is_direct {
		wrap_for_valid_iterator_prototype_object()
	} else {
		object_value_with_prototype({}, hidden, builtin_iterator_prototype_object(),
			'Array Iterator')
	}
	return object_value_with_prototype({}, hidden, prototype, 'Iterator')
}

fn iterator_detachment_sensitive(iterator Value) bool {
	return object_property_lookup(iterator, iterator_detachment_sensitive_key).truthy()
}

fn iterator_object_slot(iterator Value) ?int {
	slot_value := iterator.hidden[iterator_slot_key] or { return none }
	if slot_value.kind != .number {
		return none
	}
	return int(slot_value.number)
}

fn iterator_prototype_hidden(slot int) map[string]Value {
	mut hidden := iterator_helper_methods_hidden(slot)
	hidden['next'] = iterator_prototype_method(iterator_next_native, slot, 'next', 0)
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
	return runtime.iterator_object_items_with_next(iterator, next)
}

fn (mut runtime Runtime) iterator_object_items_with_next(iterator Value, initial_next Value) ![]Value {
	mut next := initial_next
	mut items := []Value{}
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
			return items
		}
		if result.kind != .object {
			runtime.throw_type_error('iterator next result is not an object')
			return items
		}
		runtime.last_call_function_updated = false
		runtime.last_call_function_value = undefined_value()
		done := runtime.object_get_property_value(result, 'done')!
		if runtime.throwing {
			return items
		}
		if runtime.last_call_function_updated {
			next = function_with_shared_closure_updates(next, runtime.last_call_function_value)
		}
		if done.truthy() {
			break
		}
		runtime.last_call_function_updated = false
		runtime.last_call_function_value = undefined_value()
		value := runtime.object_get_property_value(result, 'value')!
		if runtime.throwing {
			return items
		}
		if runtime.last_call_function_updated {
			next = function_with_shared_closure_updates(next, runtime.last_call_function_value)
		}
		items << value
	}
	return items
}

fn (mut runtime Runtime) call_iterator_next(func Value) !Value {
	slot := int(func.number)
	if runtime.iterator_slot_is_executing_helper(slot) {
		return runtime.throw_type_error('Iterator helper generator is already running')
	}
	result := runtime.call_iterator_next_slot(slot) or {
		runtime.clear_last_call_function_update()
		return err
	}
	runtime.clear_last_call_function_update()
	return result
}

fn (mut runtime Runtime) call_iterator_next_with_receiver(func Value, receiver Value) !Value {
	slot_value := receiver.hidden[iterator_slot_key] or {
		return runtime.throw_type_error('Iterator.prototype.next receiver is not an iterator')
	}
	func_slot := int(func.number)
	if slot_value.kind != .number
		|| (func_slot != iterator_prototype_unbound_slot && int(slot_value.number) != func_slot) {
		return runtime.throw_type_error('Iterator.prototype.next receiver is not an iterator')
	}
	if runtime.iterator_slot_is_executing_helper(int(slot_value.number)) {
		return runtime.throw_type_error('Iterator helper generator is already running')
	}
	result := runtime.call_iterator_next_slot(int(slot_value.number)) or {
		runtime.clear_last_call_function_update()
		return err
	}
	runtime.clear_last_call_function_update()
	return result
}

fn (runtime Runtime) iterator_slot_is_executing_helper(slot int) bool {
	if slot < 0 || slot >= runtime.iterator_slots.len {
		return false
	}
	iterator_slot := runtime.iterator_slots[slot]
	return (iterator_slot.is_map && iterator_slot.map_executing)
		|| (iterator_slot.is_filter && iterator_slot.filter_executing)
		|| (iterator_slot.is_take && iterator_slot.take_executing)
		|| (iterator_slot.is_drop && iterator_slot.drop_executing)
		|| (iterator_slot.is_flat_map && iterator_slot.flat_map_executing)
}

fn (mut runtime Runtime) call_iterator_next_slot(slot int) !Value {
	step := runtime.iterator_next_step_slot(slot)!
	if runtime.throwing {
		return undefined_value()
	}
	if step.done {
		return iterator_result(undefined_value(), true)
	}
	return iterator_result(step.value, false)
}

fn (mut runtime Runtime) iterator_next_step_slot(slot int) !IteratorNextStep {
	runtime.validate_iterator_slot(slot)!
	if runtime.iterator_slots[slot].done {
		return IteratorNextStep{
			done: true
		}
	}
	if runtime.iterator_slots[slot].is_direct {
		return runtime.direct_iterator_next_step_slot(slot)
	}
	if runtime.iterator_slots[slot].is_concat {
		return runtime.concat_iterator_next_step_slot(slot)
	}
	if runtime.iterator_slots[slot].is_zip {
		return runtime.zip_iterator_next_step_slot(slot)
	}
	if runtime.iterator_slots[slot].is_map {
		return runtime.map_iterator_next_step_slot(slot)
	}
	if runtime.iterator_slots[slot].is_filter {
		return runtime.filter_iterator_next_step_slot(slot)
	}
	if runtime.iterator_slots[slot].is_take {
		return runtime.take_iterator_next_step_slot(slot)
	}
	if runtime.iterator_slots[slot].is_drop {
		return runtime.drop_iterator_next_step_slot(slot)
	}
	if runtime.iterator_slots[slot].is_flat_map {
		return runtime.flat_map_iterator_next_step_slot(slot)
	}
	if is_typed_array_value(runtime.iterator_slots[slot].source) {
		return runtime.typed_array_iterator_next_step_slot(slot)
	}
	items := runtime.iterator_slot_items(slot)!
	if runtime.iterator_slots[slot].index >= items.len {
		runtime.iterator_slots[slot].done = true
		return IteratorNextStep{
			done: true
		}
	}
	index := runtime.iterator_slots[slot].index
	value := iterator_slot_value(runtime.iterator_slots[slot].item_kind, index, items[index])
	runtime.iterator_slots[slot].index++
	return IteratorNextStep{
		value: value
	}
}

fn (mut runtime Runtime) typed_array_iterator_next_step_slot(slot int) !IteratorNextStep {
	source := runtime.iterator_slots[slot].source
	if runtime.typed_array_view_out_of_bounds(source) {
		runtime.throw_type_error('TypedArray view is out of bounds')
		return IteratorNextStep{
			done: true
		}
	}
	index := runtime.iterator_slots[slot].index
	length := runtime.typed_array_current_length(source)
	if index >= length {
		runtime.iterator_slots[slot].done = true
		return IteratorNextStep{
			done: true
		}
	}
	item := runtime.typed_array_current_index_value(source, index)!
	value := iterator_slot_value(runtime.iterator_slots[slot].item_kind, index, item)
	runtime.iterator_slots[slot].index++
	return IteratorNextStep{
		value: value
	}
}

fn (runtime Runtime) typed_array_view_out_of_bounds(view Value) bool {
	buffer := runtime.typed_array_backing_buffer(view) or { return false }
	if runtime.array_buffer_is_detached(buffer) {
		return false
	}
	byte_offset := typed_array_byte_offset_value(view)
	if byte_offset > buffer.items.len {
		return true
	}
	if !object_property_lookup(view, 'fixedLength').truthy() {
		return false
	}
	byte_end := byte_offset + array_logical_length(view) * typed_array_bytes(view.text)
	return byte_end > buffer.items.len
}

fn iterator_slot_value(item_kind string, index int, item Value) Value {
	match item_kind {
		'key' {
			return number_value(index)
		}
		'entry' {
			return array_value([number_value(index), item])
		}
		'set_entry' {
			return array_value([item, item])
		}
		'map_key' {
			return map_iterator_entry_part(item, 0)
		}
		'map_value' {
			return map_iterator_entry_part(item, 1)
		}
		'map_entry' {
			return map_iterator_entry_value(item)
		}
		else {}
	}

	return item
}

fn map_iterator_entry_part(item Value, index int) Value {
	if item.kind == .array && item.items.len > index {
		return item.items[index]
	}
	return undefined_value()
}

fn map_iterator_entry_value(item Value) Value {
	key := map_iterator_entry_part(item, 0)
	value := map_iterator_entry_part(item, 1)
	return array_value([key, value])
}

fn (mut runtime Runtime) call_iterator_map(func Value, values []Value) !Value {
	return runtime.call_iterator_map_slot(int(func.number), values)
}

fn (mut runtime Runtime) call_iterator_filter(func Value, values []Value) !Value {
	return runtime.call_iterator_filter_slot(int(func.number), values)
}

fn (mut runtime Runtime) call_iterator_take(func Value, values []Value) !Value {
	return runtime.call_iterator_take_slot(int(func.number), values)
}

fn (mut runtime Runtime) call_iterator_drop(func Value, values []Value) !Value {
	return runtime.call_iterator_drop_slot(int(func.number), values)
}
