module veloscript_core

const symbol_iterator_key = 'iterator'
const symbol_property_prefix = '__veloscript_symbol__:'
const iterator_factory_native = '__veloscript_iterator_factory__'
const iterator_next_native = '__veloscript_iterator_next__'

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
		&& (func.text == iterator_factory_native || func.text == iterator_next_native)
}

fn (mut runtime Runtime) call_iterator_native_function_values(func Value, _ []Value) !Value {
	if func.text == iterator_factory_native {
		return runtime.call_iterator_factory(func)
	}
	if func.text == iterator_next_native {
		return runtime.call_iterator_next(func)
	}
	return error('unsupported iterator native function ${func.text}')
}

fn (mut runtime Runtime) call_iterator_factory(func Value) !Value {
	slot := int(func.number)
	if slot < 0 || slot >= runtime.iterator_factory_slots.len {
		return error('invalid iterator factory slot')
	}
	iterator_slot := runtime.iterator_slots.len
	runtime.iterator_slots << IteratorSlot{
		items: runtime.iterator_factory_slots[slot].items.clone()
	}
	return object_value_with_hidden({}, {
		'next': native_function_value(iterator_next_native, iterator_slot)
	}, 'Iterator')
}

fn (mut runtime Runtime) call_iterator_next(func Value) !Value {
	slot := int(func.number)
	if slot < 0 || slot >= runtime.iterator_slots.len {
		return error('invalid iterator slot')
	}
	if runtime.iterator_slots[slot].index >= runtime.iterator_slots[slot].items.len {
		return iterator_result(undefined_value(), true)
	}
	index := runtime.iterator_slots[slot].index
	value := runtime.iterator_slots[slot].items[index]
	runtime.iterator_slots[slot].index++
	return iterator_result(value, false)
}

fn iterator_result(value Value, done bool) Value {
	return object_value({
		'done':  bool_value(done)
		'value': value
	})
}
