module veloscript_core

const symbol_iterator_key = 'iterator'
const symbol_property_prefix = '__veloscript_symbol__:'
const iterator_factory_native = '__veloscript_iterator_factory__'
const iterator_next_native = '__veloscript_iterator_next__'
const iterator_identity_native = '__veloscript_iterator_identity__'
const iterator_map_native = '__veloscript_iterator_map__'
const iterator_filter_native = '__veloscript_iterator_filter__'
const iterator_take_native = '__veloscript_iterator_take__'
const iterator_to_array_native = '__veloscript_iterator_to_array__'

struct IteratorFactorySlot {
	items []Value
}

struct IteratorSlot {
mut:
	items []Value
	index int
}

fn symbol_iterator_value() Value {
	return symbol_value(symbol_iterator_key)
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

fn property_key(value Value) string {
	if value.kind == .symbol {
		return '${symbol_property_prefix}${value.text}'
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
	slot := runtime.iterator_factory_slots.len
	runtime.iterator_factory_slots << IteratorFactorySlot{
		items: items.clone()
	}
	return native_function_value(iterator_factory_native, slot)
}

fn is_iterator_native_function(func Value) bool {
	return func.kind == .native_func
		&& (func.text == iterator_factory_native || func.text == iterator_next_native
		|| func.text == iterator_identity_native || func.text == iterator_map_native
		|| func.text == iterator_filter_native || func.text == iterator_take_native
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
	return runtime.iterator_object_from_items(runtime.iterator_factory_slots[slot].items)
}

fn (mut runtime Runtime) iterator_object_from_items(items []Value) Value {
	slot := runtime.iterator_slots.len
	runtime.iterator_slots << IteratorSlot{
		items: items.clone()
	}
	return runtime.iterator_object(slot)
}

fn (mut runtime Runtime) iterator_object(slot int) Value {
	mut hidden := {
		'filter':  native_function_value(iterator_filter_native, slot)
		'map':     native_function_value(iterator_map_native, slot)
		'next':    native_function_value(iterator_next_native, slot)
		'take':    native_function_value(iterator_take_native, slot)
		'toArray': native_function_value(iterator_to_array_native, slot)
	}
	hidden[property_key(symbol_iterator_value())] = native_function_value(iterator_identity_native,
		slot)
	return object_value_with_hidden({}, hidden, 'Iterator')
}

fn (mut runtime Runtime) call_iterator_next(func Value) !Value {
	slot := int(func.number)
	runtime.validate_iterator_slot(slot)!
	if runtime.iterator_slots[slot].index >= runtime.iterator_slots[slot].items.len {
		return iterator_result(undefined_value(), true)
	}
	index := runtime.iterator_slots[slot].index
	value := runtime.iterator_slots[slot].items[index]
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
	limit := if count < 0 { 0 } else if count > items.len { items.len } else { count }
	return runtime.iterator_object_from_items(items[..limit])
}

fn (mut runtime Runtime) call_iterator_to_array(func Value) !Value {
	return array_value(runtime.iterator_remaining_items(int(func.number))!)
}

fn (mut runtime Runtime) iterator_remaining_items(slot int) ![]Value {
	runtime.validate_iterator_slot(slot)!
	start := runtime.iterator_slots[slot].index
	items := runtime.iterator_slots[slot].items[start..].clone()
	runtime.iterator_slots[slot].index = runtime.iterator_slots[slot].items.len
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
	return object_value({
		'done':  bool_value(done)
		'value': value
	})
}
