module veloscript_core

import math

const array_splice_sparse_threshold = 1_000_000.0

struct ArraySplicePlan {
	length              f64
	actual_start        f64
	actual_delete_count f64
	insert_count        int
	new_length          f64
}

fn (mut runtime Runtime) array_splice(target Expr, base Value, args []Expr) !Value {
	receiver := array_receiver_name(target, 'splice')!
	value := runtime.array_splice_values(base, runtime.eval_argument_values(args)!)!
	if runtime.last_call_this_updated {
		runtime.assign_name(receiver, runtime.last_call_this_value)
	}
	return value
}

fn (mut runtime Runtime) array_splice_values(receiver Value, values []Value) !Value {
	if receiver.is_nullish() {
		return runtime.throw_type_error('Array.prototype.splice receiver is not object coercible')
	}
	if receiver.kind == .str {
		return runtime.throw_type_error('Array.prototype.splice receiver has read-only length')
	}
	object_receiver := runtime.array_callback_receiver(receiver)
	receiver_ref := runtime.array_callback_receiver_ref(object_receiver)
	mut current_receiver := runtime.array_callback_live_receiver(object_receiver, receiver_ref)
	length := runtime.array_like_length_number_value(current_receiver)!
	if runtime.throwing {
		runtime.clear_array_splice_nested_this_update()
		return undefined_value()
	}
	splice_plan := runtime.array_splice_plan(values, length)!
	if runtime.throwing {
		runtime.clear_array_splice_nested_this_update()
		return undefined_value()
	}
	if splice_plan.new_length > js_max_safe_integer {
		runtime.clear_array_splice_nested_this_update()
		return runtime.throw_type_error('Array.prototype.splice length exceeds maximum safe integer')
	}
	mut removed := runtime.array_species_construct_result_number(object_receiver,
		splice_plan.actual_delete_count)!
	if runtime.throwing {
		return undefined_value()
	}
	removed = runtime.array_splice_collect_removed(removed, current_receiver, splice_plan)!
	if runtime.throwing {
		return undefined_value()
	}
	current_receiver = runtime.array_splice_live_receiver(object_receiver, current_receiver,
		receiver_ref)
	if f64(splice_plan.insert_count) < splice_plan.actual_delete_count {
		current_receiver = runtime.array_splice_shift_left(current_receiver, object_receiver,
			receiver_ref, splice_plan)!
	} else if f64(splice_plan.insert_count) > splice_plan.actual_delete_count {
		current_receiver = runtime.array_splice_shift_right(current_receiver, object_receiver,
			receiver_ref, splice_plan)!
	}
	if runtime.throwing {
		return undefined_value()
	}
	if values.len > 2 {
		for insert_index, value in values[2..] {
			key := trim_number(splice_plan.actual_start + f64(insert_index))
			current_receiver = runtime.array_splice_set_property(current_receiver, key, value,
				receiver_ref)!
			if runtime.throwing {
				return undefined_value()
			}
		}
	}
	length_setter := array_splice_length_uses_setter(current_receiver)
	updated := runtime.array_mutation_set_length(current_receiver, splice_plan.new_length)!
	if runtime.throwing {
		return undefined_value()
	}
	final_receiver := if length_setter {
		runtime.array_splice_live_receiver(object_receiver, updated, receiver_ref)
	} else {
		updated
	}
	runtime.mark_array_splice_receiver_updated(final_receiver)
	return removed
}

fn (mut runtime Runtime) array_splice_plan(values []Value, length f64) !ArraySplicePlan {
	relative_start := if values.len > 0 {
		runtime.array_splice_to_integer(values[0])!
	} else {
		0.0
	}
	if runtime.throwing {
		return ArraySplicePlan{}
	}
	actual_start := array_splice_actual_start(relative_start, length)
	mut insert_count := 0
	mut actual_delete_count := 0.0
	if values.len == 1 {
		actual_delete_count = length - actual_start
	} else if values.len > 1 {
		insert_count = values.len - 2
		delete_count := runtime.array_splice_to_integer(values[1])!
		if runtime.throwing {
			return ArraySplicePlan{}
		}
		actual_delete_count = array_splice_clamp_delete_count(delete_count, length - actual_start)
	}
	return ArraySplicePlan{
		length:              length
		actual_start:        actual_start
		actual_delete_count: actual_delete_count
		insert_count:        insert_count
		new_length:          length + f64(insert_count) - actual_delete_count
	}
}

fn (mut runtime Runtime) array_splice_to_integer(value Value) !f64 {
	number := runtime.to_number_value(value)!
	if runtime.throwing {
		return 0.0
	}
	if is_nan_number(number) || number == 0 {
		return 0.0
	}
	if !is_finite_number(number) {
		return number
	}
	return math.trunc(number)
}

fn array_splice_actual_start(relative_start f64, length f64) f64 {
	if relative_start == math.inf(-1) {
		return 0.0
	}
	if relative_start < 0 {
		adjusted := length + relative_start
		if adjusted < 0 {
			return 0.0
		}
		return adjusted
	}
	if relative_start > length {
		return length
	}
	return relative_start
}

fn array_splice_clamp_delete_count(delete_count f64, available f64) f64 {
	if delete_count <= 0 || is_nan_number(delete_count) {
		return 0.0
	}
	if delete_count > available {
		return available
	}
	return delete_count
}

fn (mut runtime Runtime) array_splice_collect_removed(result Value, source Value, plan ArraySplicePlan) !Value {
	mut removed := result
	if plan.actual_delete_count > array_splice_sparse_threshold && source.kind != .proxy {
		for from_index in array_splice_sparse_source_indices(source, plan.actual_start,

			plan.actual_start + plan.actual_delete_count) {
			from_key := trim_number(f64(from_index))
			to_key := trim_number(f64(from_index) - plan.actual_start)
			removed = runtime.array_splice_copy_removed_property(removed, source, from_key, to_key)!
			if runtime.throwing {
				return removed
			}
		}
		return runtime.array_set_constructed_length_number_or_throw(removed,
			plan.actual_delete_count)
	}
	mut offset := 0.0
	for offset < plan.actual_delete_count {
		from_key := trim_number(plan.actual_start + offset)
		to_key := trim_number(offset)
		removed = runtime.array_splice_copy_removed_property(removed, source, from_key, to_key)!
		if runtime.throwing {
			return removed
		}
		offset += 1.0
	}
	return runtime.array_set_constructed_length_number_or_throw(removed, plan.actual_delete_count)
}

fn (mut runtime Runtime) array_splice_copy_removed_property(result Value, source Value, from_key string, to_key string) !Value {
	from_exists := runtime.array_splice_has_property(source, from_key)!
	if runtime.throwing || !from_exists {
		return result
	}
	from_value := runtime.array_splice_get_property(source, from_key)!
	if runtime.throwing {
		return result
	}
	return runtime.array_create_data_property_or_throw(result, to_key, from_value)
}

fn (mut runtime Runtime) array_splice_shift_left(receiver Value, original Value, receiver_ref string, plan ArraySplicePlan) !Value {
	if plan.length > array_splice_sparse_threshold && receiver.kind != .proxy {
		return runtime.array_splice_shift_left_sparse(receiver, original, receiver_ref, plan)
	}
	mut current_receiver := receiver
	mut index := plan.actual_start
	limit := plan.length - plan.actual_delete_count
	for index < limit {
		from_key := trim_number(index + plan.actual_delete_count)
		to_key := trim_number(index + f64(plan.insert_count))
		current_receiver = runtime.array_splice_move_property(current_receiver, original,
			receiver_ref, from_key, to_key)!
		if runtime.throwing {
			return current_receiver
		}
		index += 1.0
	}
	mut delete_index := plan.length
	delete_limit := plan.length - plan.actual_delete_count + f64(plan.insert_count)
	for delete_index > delete_limit {
		key := trim_number(delete_index - 1.0)
		current_receiver =
			runtime.array_splice_delete_property(current_receiver, key, receiver_ref)!
		if runtime.throwing {
			return current_receiver
		}
		delete_index -= 1.0
	}
	return current_receiver
}

fn (mut runtime Runtime) array_splice_shift_right(receiver Value, original Value, receiver_ref string, plan ArraySplicePlan) !Value {
	if plan.length > array_splice_sparse_threshold && receiver.kind != .proxy {
		return runtime.array_splice_shift_right_sparse(receiver, original, receiver_ref, plan)
	}
	mut current_receiver := receiver
	mut index := plan.length - plan.actual_delete_count
	for index > plan.actual_start {
		from_key := trim_number(index + plan.actual_delete_count - 1.0)
		to_key := trim_number(index + f64(plan.insert_count) - 1.0)
		current_receiver = runtime.array_splice_move_property(current_receiver, original,
			receiver_ref, from_key, to_key)!
		if runtime.throwing {
			return current_receiver
		}
		index -= 1.0
	}
	return current_receiver
}

fn (mut runtime Runtime) array_splice_shift_left_sparse(receiver Value, original Value, receiver_ref string, plan ArraySplicePlan) !Value {
	mut current_receiver := receiver
	for move_index in array_splice_left_move_indices(receiver, plan) {
		from_key := trim_number(f64(move_index) + plan.actual_delete_count)
		to_key := trim_number(f64(move_index) + f64(plan.insert_count))
		current_receiver = runtime.array_splice_move_property(current_receiver, original,
			receiver_ref, from_key, to_key)!
		if runtime.throwing {
			return current_receiver
		}
	}
	for delete_index in array_splice_tail_delete_indices(receiver, plan) {
		current_receiver = runtime.array_splice_delete_property(current_receiver,
			trim_number(f64(delete_index)), receiver_ref)!
		if runtime.throwing {
			return current_receiver
		}
	}
	return current_receiver
}

fn (mut runtime Runtime) array_splice_shift_right_sparse(receiver Value, original Value, receiver_ref string, plan ArraySplicePlan) !Value {
	mut current_receiver := receiver
	move_indices := array_splice_right_move_indices(receiver, plan)
	for offset := move_indices.len - 1; offset >= 0; offset-- {
		move_index := f64(move_indices[offset])
		from_key := trim_number(move_index + plan.actual_delete_count - 1.0)
		to_key := trim_number(move_index + f64(plan.insert_count) - 1.0)
		current_receiver = runtime.array_splice_move_property(current_receiver, original,
			receiver_ref, from_key, to_key)!
		if runtime.throwing {
			return current_receiver
		}
		if offset == 0 {
			break
		}
	}
	return current_receiver
}

fn (mut runtime Runtime) array_splice_move_property(receiver Value, original Value, receiver_ref string, from_key string, to_key string) !Value {
	from_exists := runtime.array_splice_has_property(receiver, from_key)!
	if runtime.throwing {
		return receiver
	}
	if from_exists {
		from_value := runtime.array_splice_get_property(receiver, from_key)!
		if runtime.throwing {
			return receiver
		}
		live_receiver := runtime.array_splice_live_receiver(original, receiver, receiver_ref)
		return runtime.array_splice_set_property(live_receiver, to_key, from_value, receiver_ref)
	}
	return runtime.array_splice_delete_property(receiver, to_key, receiver_ref)
}

fn (mut runtime Runtime) array_splice_has_property(receiver Value, key string) !bool {
	if receiver.kind == .proxy {
		return runtime.proxy_has(receiver, key)
	}
	return runtime.array_like_has_property(receiver, key)
}

fn (mut runtime Runtime) array_splice_get_property(receiver Value, key string) !Value {
	if receiver.kind == .proxy {
		return runtime.proxy_get(receiver, key)
	}
	return runtime.array_like_index_number_value(receiver, key.f64())
}

fn (mut runtime Runtime) array_splice_set_property(receiver Value, key string, value Value, receiver_ref string) !Value {
	result := runtime.array_mutation_set_property(receiver, key, value, receiver_ref, 'splice')!
	if runtime.throwing {
		return receiver
	}
	return runtime.array_splice_commit_receiver(receiver_ref, result.value)
}

fn (mut runtime Runtime) array_splice_delete_property(receiver Value, key string, receiver_ref string) !Value {
	updated := runtime.array_mutation_delete_property(receiver, key)!
	if runtime.throwing {
		return receiver
	}
	return runtime.array_splice_commit_receiver(receiver_ref, updated)
}

fn array_splice_sparse_source_indices(receiver Value, start f64, end f64) []i64 {
	mut seen := map[i64]bool{}
	array_splice_collect_indices(receiver.fields, start, end, mut seen)
	array_splice_collect_indices(receiver.hidden, start, end, mut seen)
	array_splice_collect_indices(receiver.proto_fields, start, end, mut seen)
	array_splice_collect_indices(receiver.proto_hidden, start, end, mut seen)
	mut indices := seen.keys()
	indices.sort()
	return indices
}

fn array_splice_left_move_indices(receiver Value, plan ArraySplicePlan) []i64 {
	mut seen := map[i64]bool{}
	from_start := plan.actual_start + plan.actual_delete_count
	from_end := plan.length
	to_start := plan.actual_start + f64(plan.insert_count)
	to_end := plan.length - plan.actual_delete_count + f64(plan.insert_count)
	array_splice_collect_shift_indices(receiver, from_start, from_end, -plan.actual_delete_count, mut
		seen)
	array_splice_collect_own_shift_indices(receiver, to_start, to_end, -f64(plan.insert_count), mut
		seen)
	mut indices := seen.keys()
	indices.sort()
	return indices
}

fn array_splice_right_move_indices(receiver Value, plan ArraySplicePlan) []i64 {
	mut seen := map[i64]bool{}
	from_start := plan.actual_start + plan.actual_delete_count
	from_end := plan.length
	to_start := plan.actual_start + f64(plan.insert_count)
	to_end := plan.length - plan.actual_delete_count + f64(plan.insert_count)
	array_splice_collect_shift_indices(receiver, from_start, from_end,
		1.0 - plan.actual_delete_count, mut seen)
	array_splice_collect_own_shift_indices(receiver, to_start, to_end,
		1.0 - f64(plan.insert_count), mut seen)
	mut indices := seen.keys()
	indices.sort()
	return indices
}

fn array_splice_tail_delete_indices(receiver Value, plan ArraySplicePlan) []i64 {
	mut seen := map[i64]bool{}
	start := plan.length - plan.actual_delete_count + f64(plan.insert_count)
	array_splice_collect_own_indices(receiver.fields, start, plan.length, mut seen)
	array_splice_collect_own_indices(receiver.hidden, start, plan.length, mut seen)
	mut indices := seen.keys()
	indices.sort()
	indices.reverse_in_place()
	return indices
}

fn array_splice_collect_shift_indices(receiver Value, start f64, end f64, delta f64, mut seen map[i64]bool) {
	array_splice_collect_shift_index_map(receiver.fields, start, end, delta, mut seen)
	array_splice_collect_shift_index_map(receiver.hidden, start, end, delta, mut seen)
	array_splice_collect_shift_index_map(receiver.proto_fields, start, end, delta, mut seen)
	array_splice_collect_shift_index_map(receiver.proto_hidden, start, end, delta, mut seen)
}

fn array_splice_collect_own_shift_indices(receiver Value, start f64, end f64, delta f64, mut seen map[i64]bool) {
	array_splice_collect_shift_index_map(receiver.fields, start, end, delta, mut seen)
	array_splice_collect_shift_index_map(receiver.hidden, start, end, delta, mut seen)
}

fn array_splice_collect_shift_index_map(values map[string]Value, start f64, end f64, delta f64, mut seen map[i64]bool) {
	for raw_key, _ in values {
		key := accessor_visible_key(raw_key)
		index := array_splice_property_index(key) or { continue }
		index_number := f64(index)
		if index_number < start || index_number >= end {
			continue
		}
		move_index := index_number + delta
		if move_index >= 0 && move_index == math.trunc(move_index) {
			seen[i64(move_index)] = true
		}
	}
}

fn array_splice_collect_indices(values map[string]Value, start f64, end f64, mut seen map[i64]bool) {
	for raw_key, _ in values {
		key := accessor_visible_key(raw_key)
		index := array_splice_property_index(key) or { continue }
		index_number := f64(index)
		if index_number >= start && index_number < end {
			seen[index] = true
		}
	}
}

fn array_splice_collect_own_indices(values map[string]Value, start f64, end f64, mut seen map[i64]bool) {
	for raw_key, _ in values {
		key := accessor_visible_key(raw_key)
		index := array_splice_property_index(key) or { continue }
		index_number := f64(index)
		if index_number >= start && index_number < end {
			seen[index] = true
		}
	}
}

fn array_splice_property_index(key string) ?i64 {
	if key == '' || (key.len > 1 && key[0] == `0`) {
		return none
	}
	for ch in key {
		if ch < `0` || ch > `9` {
			return none
		}
	}
	index := key.i64()
	if index < 0 || index.str() != key {
		return none
	}
	return index
}

fn array_splice_length_uses_setter(receiver Value) bool {
	if receiver.kind !in [.object, .func, .native_func, .date] {
		return false
	}
	return is_callable(object_property_lookup(receiver, accessor_set_key('length')))
}

fn (mut runtime Runtime) array_splice_commit_receiver(receiver_ref string, updated Value) Value {
	runtime.mark_array_splice_receiver_updated(updated)
	if receiver_ref == '' {
		return updated
	}
	runtime.assign_name(receiver_ref, updated)
	return runtime.lookup(receiver_ref) or { updated }
}

fn (mut runtime Runtime) array_splice_live_receiver(original Value, current Value, receiver_ref string) Value {
	if receiver_ref == '' {
		return current
	}
	return runtime.array_callback_live_receiver(original, receiver_ref)
}

fn (mut runtime Runtime) clear_array_splice_nested_this_update() {
	runtime.last_call_this_updated = false
	runtime.last_call_this_value = undefined_value()
}

fn (mut runtime Runtime) mark_array_splice_receiver_updated(updated Value) {
	runtime.last_call_this_updated = true
	runtime.last_call_this_value = updated
}
