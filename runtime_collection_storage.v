module veloscript_core

fn (mut runtime Runtime) collection_callback(args []Expr) !Value {
	if args.len == 0 {
		return runtime.throw_type_error('collection callback must be a function')
	}
	callback := runtime.eval_expr(args[0])!
	if !is_callable(callback) {
		return runtime.throw_type_error('collection callback must be a function')
	}
	return callback
}

fn (mut runtime Runtime) assign_collection_receiver(target Expr, value Value) {
	if target.args.len > 0 && target.args[0].kind == .identifier {
		name := target.args[0].value
		current := runtime.lookup(name) or { undefined_value() }
		runtime.sync_identity_aliases(current, value)
		runtime.assign_name(name, value)
	}
}

fn set_value_like(base Value, items []Value) Value {
	return set_value_preserve_metadata(base, items)
}

fn map_value_like(base Value, entries []Value) Value {
	return map_value_preserve_metadata(base, entries)
}

fn (mut runtime Runtime) validate_weak_collection_key(base Value, key Value) !Value {
	if base.text != 'WeakMap' && base.text != 'WeakSet' {
		return undefined_value()
	}
	return runtime.validate_weak_key_value(base.text, key)
}

fn (runtime Runtime) ensure_strong_collection_member(base Value, name string) ! {
	if base.text == 'WeakMap' || base.text == 'WeakSet' {
		return error('unsupported ${base.text}.prototype.${name}')
	}
}

fn (mut runtime Runtime) validate_weak_key_value(collection_name string, key Value) !Value {
	if !is_weak_key(key) {
		return runtime.throw_type_error('${collection_name} key must be an object')
	}
	return undefined_value()
}

fn is_weak_key(key Value) bool {
	if key.kind == .symbol {
		return !key.text.starts_with('registry:')
	}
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
		entries << array_value_owned([item, item])
	}
	return array_value_owned(entries)
}

fn map_keys(entries []Value) Value {
	mut keys := []Value{cap: entries.len}
	for entry in entries {
		if entry.kind == .array && entry.items.len >= 2 {
			keys << entry.items[0]
		}
	}
	return array_value_owned(keys)
}

fn map_values(entries []Value) Value {
	mut values := []Value{cap: entries.len}
	for entry in entries {
		if entry.kind == .array && entry.items.len >= 2 {
			values << entry.items[1]
		}
	}
	return array_value_owned(values)
}

fn map_entries(entries []Value) Value {
	mut pairs := []Value{cap: entries.len}
	for entry in entries {
		if entry.kind == .array && entry.items.len >= 2 {
			pairs << array_value_owned([entry.items[0], entry.items[1]])
		}
	}
	return array_value_owned(pairs)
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
