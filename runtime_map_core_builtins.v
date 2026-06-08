module veloscript_core

fn (mut runtime Runtime) map_set_receiver_value(receiver Value, key Value, value Value) !Value {
	runtime.validate_weak_collection_key(receiver, key)!
	if runtime.throwing {
		return undefined_value()
	}
	mut entries := receiver.items.clone()
	map_upsert(mut entries, key, value)
	result := map_value_like(receiver, entries)
	runtime.commit_collection_this_update(receiver, result)
	return result
}

fn (mut runtime Runtime) map_delete_receiver_value(receiver Value, key Value) !(Value, bool) {
	runtime.validate_weak_collection_key(receiver, key)!
	if runtime.throwing {
		return receiver, false
	}
	mut entries := receiver.items.clone()
	index := map_entry_index(entries, key)
	if index < 0 {
		return receiver, false
	}
	entries.delete(index)
	result := map_value_like(receiver, entries)
	runtime.commit_collection_this_update(receiver, result)
	return result, true
}

fn (mut runtime Runtime) map_clear_receiver_value(receiver Value) Value {
	result := map_value_like(receiver, [])
	runtime.commit_collection_this_update(receiver, result)
	return result
}

fn (mut runtime Runtime) map_get_or_insert_receiver_value(receiver Value, key Value, value Value) !Value {
	runtime.last_call_this_updated = false
	runtime.last_call_this_value = undefined_value()
	map_key := canonical_collection_key(key)
	index := map_entry_index(receiver.items, map_key)
	if index >= 0 {
		return receiver.items[index].items[1]
	}
	result := runtime.map_set_receiver_value(receiver, map_key, value)!
	inserted_index := map_entry_index(result.items, map_key)
	return map_entry_value_at(result.items, inserted_index)
}

fn (mut runtime Runtime) map_get_or_insert_computed_receiver_value(receiver Value, key Value, callback Value) !Value {
	runtime.last_call_this_updated = false
	runtime.last_call_this_value = undefined_value()
	map_key := canonical_collection_key(key)
	if !is_callable(callback) {
		return runtime.throw_type_error('Map.prototype.getOrInsertComputed callback must be a function')
	}
	index := map_entry_index(receiver.items, map_key)
	if index >= 0 {
		return receiver.items[index].items[1]
	}
	value := runtime.call_callable_value(callback, [map_key], undefined_value())!
	if runtime.throwing {
		runtime.last_call_this_updated = false
		runtime.last_call_this_value = undefined_value()
		return undefined_value()
	}
	result := runtime.map_set_receiver_value(receiver, map_key, value)!
	inserted_index := map_entry_index(result.items, map_key)
	return map_entry_value_at(result.items, inserted_index)
}

fn (mut runtime Runtime) map_for_each_exprs(receiver Value, args []Expr) !Value {
	if args.len == 0 {
		return runtime.throw_type_error('collection callback must be a function')
	}
	callback := runtime.eval_expr(args[0])!
	if !is_callable(callback) {
		return runtime.throw_type_error('collection callback must be a function')
	}
	this_arg := if args.len > 1 { runtime.eval_expr(args[1])! } else { undefined_value() }
	return runtime.map_for_each(receiver, callback, this_arg)
}

fn (mut runtime Runtime) map_for_each_values(receiver Value, values []Value) !Value {
	callback := runtime.collection_callback_value(values)!
	this_arg := if values.len > 1 { values[1] } else { undefined_value() }
	return runtime.map_for_each(receiver, callback, this_arg)
}

fn (mut runtime Runtime) map_for_each(receiver Value, callback Value, this_arg Value) !Value {
	mut entries := runtime.live_identity_value(receiver).items.clone()
	mut active := []bool{len: entries.len, init: true}
	mut previous_live := entries.clone()
	mut index := 0
	for index < entries.len {
		live_before := runtime.live_identity_value(receiver)
		key := map_entry_key(entries[index])
		live_index := map_entry_index(live_before.items, key)
		if active[index] && live_index >= 0 {
			live_entry := live_before.items[live_index]
			runtime.call_callable_value(callback, [live_entry.items[1], live_entry.items[0],
				live_before], this_arg)!
			if runtime.throwing {
				return undefined_value()
			}
		}
		live_after := runtime.live_identity_value(receiver)
		mark_map_for_each_deleted(mut active, entries, index + 1, live_after.items)
		append_map_for_each_new_entries(mut entries, mut active, previous_live, live_after.items,
			index)
		previous_live = live_after.items.clone()
		index++
	}
	return undefined_value()
}

fn mark_map_for_each_deleted(mut active []bool, entries []Value, start int, live_entries []Value) {
	if start >= entries.len {
		return
	}
	for index in start .. entries.len {
		if active[index] && map_entry_index(live_entries, map_entry_key(entries[index])) < 0 {
			active[index] = false
		}
	}
}

fn append_map_for_each_new_entries(mut entries []Value, mut active []bool, before []Value, after []Value, visited_index int) {
	for entry in after {
		key := map_entry_key(entry)
		before_index := map_entry_index(before, key)
		after_index := map_entry_index(after, key)
		if !map_for_each_pending_key(entries, active, visited_index + 1, key)
			&& (before_index < 0 || before_index != after_index) {
			entries << entry
			active << true
		}
	}
}

fn map_for_each_pending_key(entries []Value, active []bool, start int, key Value) bool {
	if start >= entries.len {
		return false
	}
	for index in start .. entries.len {
		if active[index] && same_value_zero(map_entry_key(entries[index]), key) {
			return true
		}
	}
	return false
}

fn map_entry_key(entry Value) Value {
	if entry.kind == .array && entry.items.len >= 2 {
		return entry.items[0]
	}
	return undefined_value()
}

fn map_entry_value_at(entries []Value, index int) Value {
	if index >= 0 && index < entries.len {
		entry := entries[index]
		if entry.kind == .array && entry.items.len >= 2 {
			return entry.items[1]
		}
	}
	return undefined_value()
}
