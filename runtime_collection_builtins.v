module veloscript_core

fn is_collection_constructor(name string) bool {
	return name == 'Set' || name == 'Map' || name == 'WeakSet' || name == 'WeakMap'
}

fn builtin_map_constructor() Value {
	return function_value_with_name(function_value([], []), 'Map').with_hidden_static_methods({
		'groupBy':   static_native_function('Map', 'groupBy')
		'prototype': builtin_map_prototype_object()
	})
}

fn builtin_set_constructor() Value {
	return function_value_with_name(function_value([], []), 'Set').with_hidden_static_methods({
		'prototype': builtin_set_prototype_object()
	})
}

fn builtin_map_prototype_object() Value {
	return collection_prototype_object('Map',
		['entries', 'forEach', 'get', 'has', 'keys', 'values'])
}

fn builtin_set_prototype_object() Value {
	return collection_prototype_object('Set', ['entries', 'forEach', 'has', 'keys', 'values', 'union',
		'intersection', 'difference', 'symmetricDifference', 'isSubsetOf', 'isSupersetOf',
		'isDisjointFrom'])
}

fn collection_prototype_object(name string, methods []string) Value {
	mut hidden := map[string]Value{}
	for method in methods {
		hidden[method] = collection_prototype_native_function(name, method,
			collection_method_length(method))
	}
	hidden[accessor_get_key('size')] = collection_prototype_native_function(name, 'get.size', 0)
	hidden[property_key(symbol_iterator_value())] = collection_prototype_native_function(name,
		'entries', 0)
	hidden[property_key(symbol_to_string_tag_value())] = string_value(name)
	return builtin_object_with_identity({}, hidden, '${name}.prototype', '${name}.prototype')
}

fn collection_method_length(method string) int {
	return match method {
		'union', 'intersection', 'difference', 'symmetricDifference', 'isSubsetOf', 'isSupersetOf',
		'isDisjointFrom' {
			1
		}
		'forEach', 'get', 'has' {
			1
		}
		else {
			0
		}
	}
}

fn collection_prototype_native_function(owner string, method string, length int) Value {
	return function_with_metadata(native_function_value('${owner}.prototype.${method}', 0), if method == 'get.size' {
		'get size'
	} else {
		method
	}, length)
}

fn collection_prototype_member_value(owner string, method string) Value {
	if owner == 'Set'
		&& method in ['entries', 'forEach', 'has', 'keys', 'values', 'union', 'intersection', 'difference', 'symmetricDifference', 'isSubsetOf', 'isSupersetOf', 'isDisjointFrom'] {
		return collection_prototype_native_function(owner, method, collection_method_length(method))
	}
	if owner == 'Map' && method in ['entries', 'forEach', 'get', 'has', 'keys', 'values'] {
		return collection_prototype_native_function(owner, method, collection_method_length(method))
	}
	return undefined_value()
}

fn collection_instance_member_value(base Value, method string) Value {
	if base.kind == .set {
		return collection_prototype_member_value('Set', method)
	}
	return collection_prototype_member_value('Map', method)
}

fn is_collection_prototype_native(name string) bool {
	return name.starts_with('Map.prototype.') || name.starts_with('Set.prototype.')
}

fn (mut runtime Runtime) call_collection_prototype_native_values(native_name string, receiver Value, values []Value) !Value {
	owner := native_name.all_before('.prototype.')
	method := native_name.all_after('.prototype.')
	if owner == 'Map' && receiver.kind == .map && receiver.text == '' {
		return runtime.call_map_prototype_value_method(method, receiver, values)
	}
	if owner == 'Set' && receiver.kind == .set && receiver.text == '' {
		if is_set_composition_method(method) {
			return runtime.call_set_composition_value_method(method, receiver, values)
		}
		return runtime.call_set_prototype_value_method(method, receiver, values)
	}
	return runtime.throw_type_error('${owner}.prototype.${method} receiver has incompatible type')
}

fn (mut runtime Runtime) call_set_prototype_value_method(method string, receiver Value, values []Value) !Value {
	return match method {
		'get.size' {
			number_value(receiver.items.len)
		}
		'has' {
			mut needle := undefined_value()
			if values.len > 0 {
				needle = values[0]
			}
			bool_value(set_index(receiver.items, needle) >= 0)
		}
		'keys', 'values' {
			array_value(receiver.items)
		}
		'entries' {
			set_entries(receiver.items)
		}
		'forEach' {
			callback := collection_callback_value(values)!
			for item in receiver.items {
				runtime.call_callable_value(callback, [item, item, receiver], undefined_value())!
			}
			undefined_value()
		}
		else {
			error('unsupported Set.prototype.${method}')
		}
	}
}

fn (mut runtime Runtime) call_map_prototype_value_method(method string, receiver Value, values []Value) !Value {
	return match method {
		'get.size' {
			number_value(receiver.items.len)
		}
		'get' {
			mut key := undefined_value()
			if values.len > 0 {
				key = values[0]
			}
			index := map_entry_index(receiver.items, key)
			if index < 0 {
				undefined_value()
			} else {
				receiver.items[index].items[1]
			}
		}
		'has' {
			mut key := undefined_value()
			if values.len > 0 {
				key = values[0]
			}
			bool_value(map_entry_index(receiver.items, key) >= 0)
		}
		'keys' {
			map_keys(receiver.items)
		}
		'values' {
			map_values(receiver.items)
		}
		'entries' {
			map_entries(receiver.items)
		}
		'forEach' {
			callback := collection_callback_value(values)!
			for entry in receiver.items {
				if entry.kind == .array && entry.items.len >= 2 {
					runtime.call_callable_value(callback,
						[entry.items[1], entry.items[0], receiver], undefined_value())!
				}
			}
			undefined_value()
		}
		else {
			error('unsupported Map.prototype.${method}')
		}
	}
}

fn collection_callback_value(values []Value) !Value {
	if values.len == 0 || !is_callable(values[0]) {
		return error('collection callback must be a function')
	}
	return values[0]
}

fn (mut runtime Runtime) new_collection(name string, args []Expr) !Value {
	return match name {
		'Set' { runtime.new_set(args)! }
		'Map' { runtime.new_map(args)! }
		'WeakSet' { runtime.new_weak_set(args)! }
		'WeakMap' { runtime.new_weak_map(args)! }
		else { error('unsupported collection ${name}') }
	}
}

fn (mut runtime Runtime) new_set(args []Expr) !Value {
	return runtime.new_set_values(runtime.eval_argument_values(args)!, runtime.lookup('Set') or {
		builtin_set_constructor()
	})
}

fn (mut runtime Runtime) new_set_values(values []Value, constructor Value) !Value {
	if values.len == 0 {
		return set_value_with_constructor([], constructor)
	}
	source := values[0]
	if source.kind == .undefined || source.kind == .null {
		return set_value_with_constructor([], constructor)
	}
	mut items := []Value{}
	for item in iterable_items(source)! {
		set_insert(mut items, item)
	}
	return set_value_with_constructor(items, constructor)
}

fn (mut runtime Runtime) new_map(args []Expr) !Value {
	if args.len == 0 {
		return map_value([])
	}
	source := runtime.eval_expr(args[0])!
	if source.kind == .undefined || source.kind == .null {
		return map_value([])
	}
	mut entries := []Value{}
	for pair in iterable_items(source)! {
		if pair.kind != .array || pair.items.len < 2 {
			return error('Map constructor entry is not a key/value pair')
		}
		map_upsert(mut entries, pair.items[0], pair.items[1])
	}
	return map_value(entries)
}

fn (mut runtime Runtime) new_weak_set(args []Expr) !Value {
	if args.len == 0 {
		return weak_set_value([])
	}
	source := runtime.eval_expr(args[0])!
	if source.kind == .undefined || source.kind == .null {
		return weak_set_value([])
	}
	mut items := []Value{}
	for item in iterable_items(source)! {
		validate_weak_key('WeakSet', item)!
		set_insert(mut items, item)
	}
	return weak_set_value(items)
}

fn (mut runtime Runtime) new_weak_map(args []Expr) !Value {
	if args.len == 0 {
		return weak_map_value([])
	}
	source := runtime.eval_expr(args[0])!
	if source.kind == .undefined || source.kind == .null {
		return weak_map_value([])
	}
	mut entries := []Value{}
	for pair in iterable_items(source)! {
		if pair.kind != .array || pair.items.len < 2 {
			return error('WeakMap constructor entry is not a key/value pair')
		}
		validate_weak_key('WeakMap', pair.items[0])!
		map_upsert(mut entries, pair.items[0], pair.items[1])
	}
	return weak_map_value(entries)
}

fn (mut runtime Runtime) call_map_static_values(name string, values []Value) !Value {
	return match name {
		'groupBy' { runtime.map_group_by_values(values) }
		else { error('unsupported Map.${name}') }
	}
}

fn (mut runtime Runtime) map_group_by_values(values []Value) !Value {
	if values.len < 2 {
		return error('Map.groupBy requires items and callback')
	}
	callback := values[1]
	if callback.kind != .func && callback.kind != .native_func {
		return error('Map.groupBy callback must be a function')
	}
	mut entries := []Value{}
	for index, item in iterable_items(values[0])! {
		key :=
			runtime.call_callable_value(callback, [item, number_value(index)], undefined_value())!
		map_group_append(mut entries, key, item)
	}
	return map_value(entries)
}

fn (mut runtime Runtime) call_set_member(target Expr, base Value, args []Expr) !Value {
	match target.value {
		'add' {
			value := if args.len > 0 { runtime.eval_expr(args[0])! } else { undefined_value() }
			runtime.validate_weak_collection_key(base, value)!
			mut items := base.items.clone()
			set_insert(mut items, value)
			result := set_value_like(base, items)
			runtime.assign_collection_receiver(target, result)
			return result
		}
		'has' {
			value := if args.len > 0 { runtime.eval_expr(args[0])! } else { undefined_value() }
			runtime.validate_weak_collection_key(base, value)!
			return bool_value(set_index(base.items, value) >= 0)
		}
		'delete' {
			value := if args.len > 0 { runtime.eval_expr(args[0])! } else { undefined_value() }
			runtime.validate_weak_collection_key(base, value)!
			mut items := base.items.clone()
			index := set_index(items, value)
			if index < 0 {
				return bool_value(false)
			}
			items.delete(index)
			result := set_value_like(base, items)
			runtime.assign_collection_receiver(target, result)
			return bool_value(true)
		}
		'clear' {
			runtime.ensure_strong_collection_member(base, target.value)!
			runtime.assign_collection_receiver(target, set_value_like(base, []))
			return undefined_value()
		}
		'keys', 'values' {
			runtime.ensure_strong_collection_member(base, target.value)!
			return array_value(base.items)
		}
		'entries' {
			runtime.ensure_strong_collection_member(base, target.value)!
			return set_entries(base.items)
		}
		'forEach' {
			runtime.ensure_strong_collection_member(base, target.value)!
			callback := runtime.collection_callback(args)!
			receiver := set_value(base.items)
			for item in base.items {
				runtime.call_callable_value(callback, [item, item, receiver], undefined_value())!
			}
			return undefined_value()
		}
		else {
			runtime.ensure_strong_collection_member(base, target.value)!
			if is_set_composition_method(target.value) {
				return runtime.call_set_composition_member(target.value, base, args)!
			}
			return error('unsupported Set.prototype.${target.value}')
		}
	}
}

fn (mut runtime Runtime) call_map_member(target Expr, base Value, args []Expr) !Value {
	match target.value {
		'set' {
			key := if args.len > 0 { runtime.eval_expr(args[0])! } else { undefined_value() }
			value := if args.len > 1 { runtime.eval_expr(args[1])! } else { undefined_value() }
			runtime.validate_weak_collection_key(base, key)!
			mut entries := base.items.clone()
			map_upsert(mut entries, key, value)
			result := map_value_like(base, entries)
			runtime.assign_collection_receiver(target, result)
			return result
		}
		'get' {
			key := if args.len > 0 { runtime.eval_expr(args[0])! } else { undefined_value() }
			runtime.validate_weak_collection_key(base, key)!
			index := map_entry_index(base.items, key)
			if index < 0 {
				return undefined_value()
			}
			return base.items[index].items[1]
		}
		'has' {
			key := if args.len > 0 { runtime.eval_expr(args[0])! } else { undefined_value() }
			runtime.validate_weak_collection_key(base, key)!
			return bool_value(map_entry_index(base.items, key) >= 0)
		}
		'delete' {
			key := if args.len > 0 { runtime.eval_expr(args[0])! } else { undefined_value() }
			runtime.validate_weak_collection_key(base, key)!
			mut entries := base.items.clone()
			index := map_entry_index(entries, key)
			if index < 0 {
				return bool_value(false)
			}
			entries.delete(index)
			result := map_value_like(base, entries)
			runtime.assign_collection_receiver(target, result)
			return bool_value(true)
		}
		'clear' {
			runtime.ensure_strong_collection_member(base, target.value)!
			runtime.assign_collection_receiver(target, map_value_like(base, []))
			return undefined_value()
		}
		'keys' {
			runtime.ensure_strong_collection_member(base, target.value)!
			return map_keys(base.items)
		}
		'values' {
			runtime.ensure_strong_collection_member(base, target.value)!
			return map_values(base.items)
		}
		'entries' {
			runtime.ensure_strong_collection_member(base, target.value)!
			return map_entries(base.items)
		}
		'forEach' {
			runtime.ensure_strong_collection_member(base, target.value)!
			callback := runtime.collection_callback(args)!
			receiver := map_value(base.items)
			for entry in base.items {
				if entry.kind == .array && entry.items.len >= 2 {
					runtime.call_callable_value(callback, [
						entry.items[1],
						entry.items[0],
						receiver,
					], undefined_value())!
				}
			}
			return undefined_value()
		}
		else {
			runtime.ensure_strong_collection_member(base, target.value)!
			return error('unsupported Map.prototype.${target.value}')
		}
	}
}

fn (mut runtime Runtime) collection_callback(args []Expr) !Value {
	if args.len == 0 {
		return error('collection callback required')
	}
	callback := runtime.eval_expr(args[0])!
	if callback.kind != .func && callback.kind != .native_func {
		return error('collection callback must be a function')
	}
	return callback
}

fn (mut runtime Runtime) assign_collection_receiver(target Expr, value Value) {
	if target.args.len > 0 && target.args[0].kind == .identifier {
		runtime.assign_name(target.args[0].value, value)
	}
}

fn set_value_like(base Value, items []Value) Value {
	if base.text == 'WeakSet' {
		return set_value_preserve_metadata(base, items)
	}
	return set_value_preserve_metadata(base, items)
}

fn map_value_like(base Value, entries []Value) Value {
	if base.text == 'WeakMap' {
		return map_value_preserve_metadata(base, entries)
	}
	return map_value_preserve_metadata(base, entries)
}

fn (runtime Runtime) validate_weak_collection_key(base Value, key Value) ! {
	if base.text != 'WeakMap' && base.text != 'WeakSet' {
		return
	}
	validate_weak_key(base.text, key)!
}

fn (runtime Runtime) ensure_strong_collection_member(base Value, name string) ! {
	if base.text == 'WeakMap' || base.text == 'WeakSet' {
		return error('unsupported ${base.text}.prototype.${name}')
	}
}

fn validate_weak_key(collection_name string, key Value) ! {
	if !is_weak_key(key) {
		return error('${collection_name} key must be an object')
	}
}

fn is_weak_key(key Value) bool {
	return key.kind in [.object, .array, .func, .native_func, .proxy]
}

fn set_insert(mut items []Value, value Value) {
	key := canonical_collection_key(value)
	if set_index(items, key) < 0 {
		items << key
	}
}

fn set_index(items []Value, value Value) int {
	for index, item in items {
		if same_value_zero(item, value) {
			return index
		}
	}
	return -1
}

fn map_upsert(mut entries []Value, key Value, value Value) {
	map_key := canonical_collection_key(key)
	index := map_entry_index(entries, map_key)
	entry := array_value([map_key, value])
	if index < 0 {
		entries << entry
		return
	}
	entries[index] = entry
}

fn map_group_append(mut entries []Value, key Value, item Value) {
	map_key := canonical_collection_key(key)
	index := map_entry_index(entries, map_key)
	if index < 0 {
		entries << array_value([map_key, array_value([item])])
		return
	}
	entry := entries[index]
	if entry.kind != .array || entry.items.len < 2 {
		return
	}
	mut group_items := entry.items[1].items.clone()
	group_items << item
	entries[index] = array_value([entry.items[0], array_value(group_items)])
}

fn canonical_collection_key(value Value) Value {
	if value.kind == .number && is_negative_zero_number(value.number) {
		return number_value(0.0)
	}
	return value
}

fn map_entry_index(entries []Value, key Value) int {
	for index, entry in entries {
		if entry.kind == .array && entry.items.len >= 2 && same_value_zero(entry.items[0], key) {
			return index
		}
	}
	return -1
}

fn set_entries(items []Value) Value {
	mut entries := []Value{cap: items.len}
	for item in items {
		entries << array_value([item, item])
	}
	return array_value(entries)
}

fn map_keys(entries []Value) Value {
	mut keys := []Value{cap: entries.len}
	for entry in entries {
		if entry.kind == .array && entry.items.len >= 2 {
			keys << entry.items[0]
		}
	}
	return array_value(keys)
}

fn map_values(entries []Value) Value {
	mut values := []Value{cap: entries.len}
	for entry in entries {
		if entry.kind == .array && entry.items.len >= 2 {
			values << entry.items[1]
		}
	}
	return array_value(values)
}

fn map_entries(entries []Value) Value {
	mut pairs := []Value{cap: entries.len}
	for entry in entries {
		if entry.kind == .array && entry.items.len >= 2 {
			pairs << array_value([entry.items[0], entry.items[1]])
		}
	}
	return array_value(pairs)
}

fn same_value_zero(left Value, right Value) bool {
	if left.kind != right.kind {
		return false
	}
	if left.kind == .number && left.number != left.number && right.number != right.number {
		return true
	}
	return strict_equal(left, right)
}
