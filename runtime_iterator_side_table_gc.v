module veloscript_core

const iterator_side_table_compact_threshold = 1
const iterator_side_table_mark_depth_limit = 64

struct IteratorSideTableMarks {
mut:
	iterator_slots map[int]bool
	factory_slots  map[int]bool
	seen_values    map[string]bool
}

fn (mut runtime Runtime) compact_iterator_side_tables_if_needed() {
	if runtime.call_depth > 0 || runtime.async_depth > 0 || runtime.generator_collecting {
		return
	}
	size := runtime.iterator_slots.len + runtime.iterator_factory_slots.len
	if size < iterator_side_table_compact_threshold || size == runtime.iterator_side_table_mark {
		return
	}
	runtime.compact_iterator_side_tables()
	runtime.iterator_side_table_mark = size
}

fn (mut runtime Runtime) compact_iterator_side_tables() {
	mut marks := IteratorSideTableMarks{
		iterator_slots: map[int]bool{}
		factory_slots:  map[int]bool{}
		seen_values:    map[string]bool{}
	}
	runtime.mark_iterator_side_table_roots(mut marks)
	runtime.sweep_iterator_side_tables(marks)
}

fn (mut runtime Runtime) compact_iterator_side_tables_for_memory_pressure() {
	if runtime.call_depth > 0 || runtime.async_depth > 0 || runtime.generator_collecting {
		return
	}
	size := runtime.iterator_slots.len + runtime.iterator_factory_slots.len
	if size == 0 {
		return
	}
	runtime.compact_iterator_side_tables()
	runtime.iterator_side_table_mark = size
}

fn (mut runtime Runtime) mark_iterator_side_table_roots(mut marks IteratorSideTableMarks) {
	for scope in runtime.scopes {
		for _, value in scope.values {
			runtime.mark_iterator_side_table_value(value, mut marks, 0)
		}
	}
	for value in runtime.active_iterator_roots {
		runtime.mark_iterator_side_table_value(value, mut marks, 0)
	}
	for _, value in runtime.module_cache {
		runtime.mark_iterator_side_table_value(value, mut marks, 0)
	}
	for slot in runtime.promise_slots {
		runtime.mark_iterator_side_table_value(slot.value, mut marks, 0)
		for reaction in slot.reactions {
			runtime.mark_iterator_side_table_value(reaction.fulfilled, mut marks, 0)
			runtime.mark_iterator_side_table_value(reaction.rejected, mut marks, 0)
			runtime.mark_iterator_side_table_value(reaction.finalizer, mut marks, 0)
		}
	}
	for slot in runtime.promise_all_slots {
		for value in slot.values {
			runtime.mark_iterator_side_table_value(value, mut marks, 0)
		}
	}
	for slot in runtime.promise_any_slots {
		for value in slot.errors {
			runtime.mark_iterator_side_table_value(value, mut marks, 0)
		}
	}
	for capability in runtime.promise_capabilities {
		runtime.mark_iterator_side_table_value(capability.promise, mut marks, 0)
		runtime.mark_iterator_side_table_value(capability.resolve, mut marks, 0)
		runtime.mark_iterator_side_table_value(capability.reject, mut marks, 0)
	}
	for bound in runtime.bound_functions {
		runtime.mark_iterator_side_table_value(bound.target, mut marks, 0)
		runtime.mark_iterator_side_table_value(bound.this_arg, mut marks, 0)
		for arg in bound.args {
			runtime.mark_iterator_side_table_value(arg, mut marks, 0)
		}
	}
	runtime.mark_iterator_side_table_value(runtime.return_value, mut marks, 0)
	runtime.mark_iterator_side_table_value(runtime.throw_value, mut marks, 0)
	runtime.mark_iterator_side_table_value(runtime.last_call_this_value, mut marks, 0)
	runtime.mark_iterator_side_table_value(runtime.last_call_function_value, mut marks, 0)
	runtime.mark_iterator_side_table_value(runtime.last_property_receiver_value, mut marks, 0)
}

fn (mut runtime Runtime) mark_iterator_side_table_value(value Value, mut marks IteratorSideTableMarks, depth int) {
	if depth > iterator_side_table_mark_depth_limit {
		return
	}
	if id := value_identity(value) {
		if marks.seen_values[id] {
			return
		}
		marks.seen_values[id] = true
	}
	if value.kind == .native_func {
		runtime.mark_iterator_side_table_native(value, mut marks)
	}
	if value.kind == .func {
		runtime.mark_iterator_side_table_registered_function(value, mut marks, depth)
	}
	if slot := iterator_object_slot(value) {
		runtime.mark_iterator_side_table_slot(slot, mut marks)
	}
	for _, field in value.fields {
		runtime.mark_iterator_side_table_value(field, mut marks, depth + 1)
	}
	for _, hidden in value.hidden {
		runtime.mark_iterator_side_table_value(hidden, mut marks, depth + 1)
	}
	for item in value.items {
		runtime.mark_iterator_side_table_value(item, mut marks, depth + 1)
	}
	for _, captured in value.closure {
		runtime.mark_iterator_side_table_value(captured, mut marks, depth + 1)
	}
	for _, method in value.methods {
		runtime.mark_iterator_side_table_value(method, mut marks, depth + 1)
	}
}

fn (mut runtime Runtime) mark_iterator_side_table_registered_function(value Value, mut marks IteratorSideTableMarks, depth int) {
	id := function_identity(value) or { return }
	if registered := runtime.function_registry[id] {
		runtime.mark_iterator_side_table_value(registered, mut marks, depth + 1)
	}
	if closure := runtime.function_closure_envs[id] {
		for _, captured in closure {
			runtime.mark_iterator_side_table_value(captured, mut marks, depth + 1)
		}
	}
}

fn (mut runtime Runtime) mark_iterator_side_table_native(value Value, mut marks IteratorSideTableMarks) {
	slot := int(value.number)
	if value.text == iterator_factory_native {
		runtime.mark_iterator_side_table_factory(slot, mut marks)
		return
	}
	if iterator_native_function_uses_slot(value.text) {
		runtime.mark_iterator_side_table_slot(slot, mut marks)
	}
}

fn iterator_native_function_uses_slot(name string) bool {
	return name in [iterator_next_native, iterator_return_native, iterator_identity_native,
		iterator_map_native, iterator_filter_native, iterator_take_native, iterator_drop_native,
		iterator_flat_map_native, iterator_some_native, iterator_every_native, iterator_find_native,
		iterator_reduce_native, iterator_for_each_native, iterator_to_array_native]
}

fn (mut runtime Runtime) mark_iterator_side_table_factory(slot int, mut marks IteratorSideTableMarks) {
	if slot < 0 || slot >= runtime.iterator_factory_slots.len || marks.factory_slots[slot] {
		return
	}
	marks.factory_slots[slot] = true
	factory := runtime.iterator_factory_slots[slot]
	for item in factory.items {
		runtime.mark_iterator_side_table_value(item, mut marks, 0)
	}
}

fn (mut runtime Runtime) mark_iterator_side_table_slot(slot int, mut marks IteratorSideTableMarks) {
	if slot < 0 || slot >= runtime.iterator_slots.len || marks.iterator_slots[slot] {
		return
	}
	marks.iterator_slots[slot] = true
	entry := runtime.iterator_slots[slot]
	for item in entry.items {
		runtime.mark_iterator_side_table_value(item, mut marks, 0)
	}
	runtime.mark_iterator_side_table_value(entry.source, mut marks, 0)
	runtime.mark_iterator_side_table_value(entry.direct_iterator, mut marks, 0)
	runtime.mark_iterator_side_table_value(entry.direct_next, mut marks, 0)
	for item in entry.concat_iterables {
		runtime.mark_iterator_side_table_value(item.iterable, mut marks, 0)
		runtime.mark_iterator_side_table_value(item.open_method, mut marks, 0)
	}
	runtime.mark_iterator_side_table_value(entry.concat_current, mut marks, 0)
	runtime.mark_iterator_side_table_value(entry.concat_current_next, mut marks, 0)
	for item in entry.zip_entries {
		runtime.mark_iterator_side_table_value(item.key, mut marks, 0)
		runtime.mark_iterator_side_table_value(item.iterator, mut marks, 0)
		runtime.mark_iterator_side_table_value(item.next, mut marks, 0)
		runtime.mark_iterator_side_table_value(item.padding, mut marks, 0)
	}
	runtime.mark_iterator_side_table_value(entry.map_callback, mut marks, 0)
	runtime.mark_iterator_side_table_value(entry.filter_callback, mut marks, 0)
	runtime.mark_iterator_side_table_value(entry.flat_map_callback, mut marks, 0)
	runtime.mark_iterator_side_table_value(entry.flat_map_inner_iterator, mut marks, 0)
	runtime.mark_iterator_side_table_value(entry.flat_map_inner_next, mut marks, 0)
}

fn (mut runtime Runtime) sweep_iterator_side_tables(marks IteratorSideTableMarks) {
	for index in 0 .. runtime.iterator_slots.len {
		if !marks.iterator_slots[index] {
			runtime.iterator_slots[index] = IteratorSlot{
				done: true
			}
		}
	}
	for index in 0 .. runtime.iterator_factory_slots.len {
		if !marks.factory_slots[index] {
			runtime.iterator_factory_slots[index] = IteratorFactorySlot{}
		}
	}
}
