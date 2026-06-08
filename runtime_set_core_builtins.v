module veloscript_core

fn (mut runtime Runtime) collection_callback_value(values []Value) !Value {
	if values.len == 0 || !is_callable(values[0]) {
		return runtime.throw_type_error('collection callback must be a function')
	}
	return values[0]
}

fn (mut runtime Runtime) set_add_receiver_value(receiver Value, value Value) !Value {
	runtime.validate_weak_collection_key(receiver, value)!
	if runtime.throwing {
		return undefined_value()
	}
	mut items := receiver.items.clone()
	original_len := items.len
	set_insert(mut items, value)
	result := set_value_like(receiver, items)
	if items.len != original_len {
		runtime.commit_collection_this_update(receiver, result)
	}
	return result
}

fn (mut runtime Runtime) set_delete_receiver_value(receiver Value, value Value) !(Value, bool) {
	runtime.validate_weak_collection_key(receiver, value)!
	if runtime.throwing {
		return receiver, false
	}
	mut items := receiver.items.clone()
	index := set_index(items, value)
	if index < 0 {
		return receiver, false
	}
	items.delete(index)
	result := set_value_like(receiver, items)
	runtime.commit_collection_this_update(receiver, result)
	return result, true
}

fn (mut runtime Runtime) set_clear_receiver_value(receiver Value) Value {
	result := set_value_like(receiver, [])
	runtime.commit_collection_this_update(receiver, result)
	return result
}

fn (mut runtime Runtime) commit_collection_this_update(receiver Value, updated Value) {
	runtime.last_call_this_updated = true
	runtime.last_call_this_value = updated
	if id := collection_identity(receiver) {
		runtime.collection_current_by_id[id] = updated
	}
	runtime.sync_identity_aliases(receiver, updated)
}

fn (mut runtime Runtime) set_for_each_exprs(receiver Value, args []Expr) !Value {
	if args.len == 0 {
		return runtime.throw_type_error('collection callback must be a function')
	}
	callback := runtime.eval_expr(args[0])!
	if !is_callable(callback) {
		return runtime.throw_type_error('collection callback must be a function')
	}
	this_arg := if args.len > 1 { runtime.eval_expr(args[1])! } else { undefined_value() }
	return runtime.set_for_each(receiver, callback, this_arg)
}

fn (mut runtime Runtime) set_for_each_values(receiver Value, values []Value) !Value {
	callback := runtime.collection_callback_value(values)!
	this_arg := if values.len > 1 { values[1] } else { undefined_value() }
	return runtime.set_for_each(receiver, callback, this_arg)
}

fn (mut runtime Runtime) set_for_each(receiver Value, callback Value, this_arg Value) !Value {
	mut entries := runtime.live_identity_value(receiver).items.clone()
	mut active := []bool{len: entries.len, init: true}
	mut previous_live := entries.clone()
	mut index := 0
	for index < entries.len {
		live_before := runtime.live_identity_value(receiver)
		item := entries[index]
		if active[index] && set_index(live_before.items, item) >= 0 {
			runtime.call_callable_value(callback, [item, item, live_before], this_arg)!
			if runtime.throwing {
				return undefined_value()
			}
		}
		live_after := runtime.live_identity_value(receiver)
		mark_set_for_each_deleted(mut active, entries, index + 1, live_after.items)
		append_set_for_each_new_entries(mut entries, mut active, previous_live, live_after.items)
		previous_live = live_after.items.clone()
		index++
	}
	return undefined_value()
}

fn mark_set_for_each_deleted(mut active []bool, entries []Value, start int, live_items []Value) {
	if start >= entries.len {
		return
	}
	for index in start .. entries.len {
		if active[index] && set_index(live_items, entries[index]) < 0 {
			active[index] = false
		}
	}
}

fn append_set_for_each_new_entries(mut entries []Value, mut active []bool, before []Value, after []Value) {
	for item in after {
		if set_index(before, item) < 0 {
			entries << item
			active << true
		}
	}
}
