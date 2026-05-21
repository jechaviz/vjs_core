module veloscript_core

fn is_collection_constructor(name string) bool {
	return name == 'Set' || name == 'Map'
}

fn (mut runtime Runtime) new_collection(name string, args []Expr) !Value {
	return match name {
		'Set' { runtime.new_set(args)! }
		'Map' { runtime.new_map(args)! }
		else { error('unsupported collection ${name}') }
	}
}

fn (mut runtime Runtime) new_set(args []Expr) !Value {
	if args.len == 0 {
		return set_value([])
	}
	source := runtime.eval_expr(args[0])!
	if source.kind == .undefined || source.kind == .null {
		return set_value([])
	}
	mut items := []Value{}
	for item in iterable_items(source)! {
		set_insert(mut items, item)
	}
	return set_value(items)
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

fn (mut runtime Runtime) call_set_member(target Expr, base Value, args []Expr) !Value {
	match target.value {
		'add' {
			value := if args.len > 0 { runtime.eval_expr(args[0])! } else { undefined_value() }
			mut items := base.items.clone()
			set_insert(mut items, value)
			result := set_value(items)
			runtime.assign_collection_receiver(target, result)
			return result
		}
		'has' {
			value := if args.len > 0 { runtime.eval_expr(args[0])! } else { undefined_value() }
			return bool_value(set_index(base.items, value) >= 0)
		}
		'delete' {
			value := if args.len > 0 { runtime.eval_expr(args[0])! } else { undefined_value() }
			mut items := base.items.clone()
			index := set_index(items, value)
			if index < 0 {
				return bool_value(false)
			}
			items.delete(index)
			result := set_value(items)
			runtime.assign_collection_receiver(target, result)
			return bool_value(true)
		}
		'clear' {
			runtime.assign_collection_receiver(target, set_value([]))
			return undefined_value()
		}
		'keys', 'values' {
			return array_value(base.items)
		}
		'entries' {
			return set_entries(base.items)
		}
		'forEach' {
			callback := runtime.collection_callback(args)!
			receiver := set_value(base.items)
			for item in base.items {
				runtime.call_callable_value(callback, [item, item, receiver], undefined_value())!
			}
			return undefined_value()
		}
		else {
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
			mut entries := base.items.clone()
			map_upsert(mut entries, key, value)
			result := map_value(entries)
			runtime.assign_collection_receiver(target, result)
			return result
		}
		'get' {
			key := if args.len > 0 { runtime.eval_expr(args[0])! } else { undefined_value() }
			index := map_entry_index(base.items, key)
			if index < 0 {
				return undefined_value()
			}
			return base.items[index].items[1]
		}
		'has' {
			key := if args.len > 0 { runtime.eval_expr(args[0])! } else { undefined_value() }
			return bool_value(map_entry_index(base.items, key) >= 0)
		}
		'delete' {
			key := if args.len > 0 { runtime.eval_expr(args[0])! } else { undefined_value() }
			mut entries := base.items.clone()
			index := map_entry_index(entries, key)
			if index < 0 {
				return bool_value(false)
			}
			entries.delete(index)
			result := map_value(entries)
			runtime.assign_collection_receiver(target, result)
			return bool_value(true)
		}
		'clear' {
			runtime.assign_collection_receiver(target, map_value([]))
			return undefined_value()
		}
		'keys' {
			return map_keys(base.items)
		}
		'values' {
			return map_values(base.items)
		}
		'entries' {
			return map_entries(base.items)
		}
		'forEach' {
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
