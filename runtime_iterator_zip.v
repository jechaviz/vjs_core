module veloscript_core

struct IteratorDirectRecord {
	iterator Value
	next     Value
}

struct IteratorZipEntry {
mut:
	key      Value
	iterator Value
	next     Value
	done     bool
	padding  Value
}

struct IteratorZipStep {
	value Value
	done  bool
	next  Value
}

fn (mut runtime Runtime) iterator_zip_values(values []Value, keyed bool) !Value {
	if values.len == 0 || !iterator_concat_is_object(values[0]) {
		return runtime.throw_type_error('Iterator.zip iterables must be an object')
	}
	mode, padding_option := runtime.iterator_zip_options(values)!
	if runtime.throwing {
		return undefined_value()
	}
	mut entries := if keyed {
		runtime.iterator_zip_keyed_entries(values[0])!
	} else {
		runtime.iterator_zip_entries(values[0])!
	}
	if runtime.throwing {
		return undefined_value()
	}
	if mode == 'longest' {
		runtime.iterator_zip_apply_padding(mut entries, padding_option, keyed)!
		if runtime.throwing {
			return undefined_value()
		}
	}
	return runtime.iterator_zip_object(entries, keyed, mode)
}

fn (mut runtime Runtime) iterator_zip_options(values []Value) !(string, Value) {
	options := if values.len > 1 { values[1] } else { undefined_value() }
	if options.kind != .undefined && !iterator_concat_is_object(options) {
		runtime.throw_type_error('Iterator.zip options must be an object')
		return '', undefined_value()
	}
	mut mode := 'shortest'
	mut padding := undefined_value()
	if options.kind != .undefined {
		mode_value := runtime.object_get_property_value(options, 'mode')!
		if runtime.throwing {
			return '', undefined_value()
		}
		if mode_value.kind != .undefined {
			if mode_value.kind != .str || mode_value.text !in ['shortest', 'longest', 'strict'] {
				runtime.throw_type_error('Iterator.zip mode is invalid')
				return '', undefined_value()
			}
			mode = mode_value.text
		}
		if mode == 'longest' {
			padding = runtime.object_get_property_value(options, 'padding')!
			if runtime.throwing {
				return '', undefined_value()
			}
			if padding.kind != .undefined && !iterator_concat_is_object(padding) {
				runtime.throw_type_error('Iterator.zip padding must be an object')
				return '', undefined_value()
			}
		}
	}
	return mode, padding
}

fn (mut runtime Runtime) iterator_zip_entries(iterables Value) ![]IteratorZipEntry {
	input := runtime.iterator_get_iterator(iterables)!
	if runtime.throwing {
		return []
	}
	mut entries := []IteratorZipEntry{}
	for {
		step := runtime.iterator_step_value(input)!
		if runtime.throwing {
			runtime.iterator_zip_close_entries_for_throw(mut entries)
			return entries
		}
		if step.done {
			return entries
		}
		record := runtime.iterator_get_flattenable(step.value)!
		if runtime.throwing {
			runtime.iterator_zip_close_entries_for_throw(mut entries)
			runtime.iterator_close_record_preserving_throw(input)
			return entries
		}
		entries << IteratorZipEntry{
			key:      number_value(entries.len)
			iterator: record.iterator
			next:     record.next
			padding:  undefined_value()
		}
	}
	return entries
}

fn (mut runtime Runtime) iterator_zip_keyed_entries(iterables Value) ![]IteratorZipEntry {
	mut entries := []IteratorZipEntry{}
	for key in runtime.iterator_zip_own_keys(iterables)! {
		current_iterables := runtime.live_identity_value(iterables)
		key_text := property_key(key)
		if current_iterables.kind == .array && key_text == 'length' {
			continue
		}
		desc := if current_iterables.kind == .proxy {
			runtime.proxy_get_own_property_descriptor(current_iterables, key_text)!
		} else {
			property_descriptor_object(own_property(current_iterables, key_text))
		}
		if runtime.throwing {
			runtime.iterator_zip_close_entries_for_throw(mut entries)
			return entries
		}
		if desc.kind == .undefined || !descriptor_value(desc, 'enumerable').truthy() {
			continue
		}
		value := runtime.object_get_property_value(current_iterables, key_text)!
		if runtime.throwing {
			runtime.iterator_zip_close_entries_for_throw(mut entries)
			return entries
		}
		if value.kind == .undefined {
			continue
		}
		record := runtime.iterator_get_flattenable(value)!
		if runtime.throwing {
			runtime.iterator_zip_close_entries_for_throw(mut entries)
			return entries
		}
		entries << IteratorZipEntry{
			key:      key
			iterator: record.iterator
			next:     record.next
			padding:  undefined_value()
		}
	}
	return entries
}

fn (mut runtime Runtime) iterator_zip_close_entries_for_throw(mut entries []IteratorZipEntry) {
	if !runtime.throwing {
		return
	}
	original_throw := runtime.throw_value
	for offset := entries.len - 1; offset >= 0; offset-- {
		entry := entries[offset]
		if entry.done {
			continue
		}
		entries[offset].done = true
		runtime.throwing = false
		runtime.throw_value = undefined_value()
		runtime.iterator_close_record(IteratorDirectRecord{
			iterator: entry.iterator
			next:     entry.next
		}) or {}
		runtime.throwing = true
		runtime.throw_value = original_throw
	}
}

fn (mut runtime Runtime) iterator_zip_own_keys(value Value) ![]Value {
	if value.kind == .proxy {
		return runtime.proxy_own_keys(value)
	}
	mut keys := own_property_names(value)!.map(string_value(it))
	keys << own_property_symbols(value)!
	return keys
}

fn property_descriptor_object(property OwnProperty) Value {
	if !property.exists {
		return undefined_value()
	}
	mut fields := {
		'enumerable':   bool_value(property.enumerable)
		'configurable': bool_value(property.configurable)
	}
	if property.accessor {
		fields['get'] = property.get
		fields['set'] = property.set
	} else {
		fields['value'] = property.value
		fields['writable'] = bool_value(property.writable)
	}
	return object_value(fields)
}

fn (mut runtime Runtime) iterator_get_iterator(value Value) !IteratorDirectRecord {
	method := runtime.object_get_property_value(value, property_key(symbol_iterator_value()))!
	if runtime.throwing {
		return IteratorDirectRecord{}
	}
	if method.is_nullish() || !is_callable(method) {
		runtime.throw_type_error('value is not iterable')
		return IteratorDirectRecord{}
	}
	iterator := runtime.call_callable_value_preserving_this_update(method, [], value)!
	if runtime.throwing {
		return IteratorDirectRecord{}
	}
	return runtime.iterator_direct_record(iterator)
}

fn (mut runtime Runtime) iterator_get_flattenable(value Value) !IteratorDirectRecord {
	if !iterator_concat_is_object(value) {
		runtime.throw_type_error('Iterator.zip item is not an object')
		return IteratorDirectRecord{}
	}
	method := runtime.object_get_property_value(value, property_key(symbol_iterator_value()))!
	if runtime.throwing {
		return IteratorDirectRecord{}
	}
	mut iterator := value
	if !method.is_nullish() {
		if !is_callable(method) {
			runtime.throw_type_error('Iterator.zip iterator method is not callable')
			return IteratorDirectRecord{}
		}
		iterator = runtime.call_callable_value_preserving_this_update(method, [], value)!
		if runtime.throwing {
			return IteratorDirectRecord{}
		}
	}
	return runtime.iterator_direct_record(iterator)
}

fn (mut runtime Runtime) iterator_direct_record(iterator Value) !IteratorDirectRecord {
	if !iterator_concat_is_object(iterator) {
		runtime.throw_type_error('iterator is not an object')
		return IteratorDirectRecord{}
	}
	next := runtime.object_get_property_value(iterator, 'next')!
	if runtime.throwing {
		return IteratorDirectRecord{}
	}
	return IteratorDirectRecord{
		iterator: iterator
		next:     next
	}
}

fn (mut runtime Runtime) iterator_step_value(record IteratorDirectRecord) !IteratorZipStep {
	if !is_callable(record.next) {
		runtime.throw_type_error('iterator next method is not callable')
		return IteratorZipStep{
			done: true
			next: record.next
		}
	}
	result := runtime.call_callable_value_preserving_this_update(record.next, [], record.iterator)!
	updated_next := if runtime.last_call_function_updated {
		runtime.last_call_function_value
	} else {
		record.next
	}
	runtime.sync_last_call_function_closure_to_live_bindings()
	if runtime.throwing {
		return IteratorZipStep{
			done: true
			next: updated_next
		}
	}
	if !iterator_concat_is_object(result) {
		runtime.throw_type_error('iterator next result is not an object')
		return IteratorZipStep{
			done: true
			next: updated_next
		}
	}
	done := runtime.object_get_property_value(result, 'done')!
	if runtime.throwing || done.truthy() {
		return IteratorZipStep{
			done: true
			next: updated_next
		}
	}
	value := runtime.object_get_property_value(result, 'value')!
	if runtime.throwing {
		return IteratorZipStep{
			done: true
			next: updated_next
		}
	}
	return IteratorZipStep{
		value: value
		next:  updated_next
	}
}

fn (mut runtime Runtime) iterator_zip_apply_padding(mut entries []IteratorZipEntry, padding Value, keyed bool) ! {
	if keyed {
		for index, entry in entries {
			entries[index].padding = runtime.iterator_zip_keyed_padding_value(entry.key, padding)!
			if runtime.throwing {
				runtime.iterator_zip_close_entries_for_throw(mut entries)
				return
			}
		}
		return
	}
	mut padding_items := []Value{}
	if padding.kind != .undefined {
		padding_record := runtime.iterator_get_iterator(padding)!
		if runtime.throwing {
			runtime.iterator_zip_close_entries_for_throw(mut entries)
			return
		}
		mut padding_done := false
		for index in 0 .. entries.len {
			step := runtime.iterator_step_value(padding_record)!
			if runtime.throwing {
				runtime.iterator_zip_close_entries_for_throw(mut entries)
				return
			}
			if step.done {
				padding_done = true
				for _ in index .. entries.len {
					padding_items << undefined_value()
				}
				break
			}
			padding_items << step.value
		}
		if !padding_done && padding_items.len == entries.len {
			runtime.iterator_close_record(padding_record)!
			if runtime.throwing {
				runtime.iterator_zip_close_entries_for_throw(mut entries)
				return
			}
		}
	}
	for padding_items.len < entries.len {
		padding_items << undefined_value()
	}
	for index, value in padding_items {
		entries[index].padding = value
	}
}

fn (mut runtime Runtime) iterator_zip_keyed_padding_value(key Value, padding Value) !Value {
	if padding.kind == .undefined {
		return undefined_value()
	}
	key_text := property_key(key)
	return runtime.object_get_property_value(padding, key_text)
}

fn (mut runtime Runtime) iterator_zip_object(entries []IteratorZipEntry, keyed bool, mode string) Value {
	slot := runtime.iterator_slots.len
	runtime.iterator_slots << IteratorSlot{
		is_zip:      true
		zip_keyed:   keyed
		zip_mode:    mode
		zip_entries: entries.clone()
	}
	return runtime.iterator_object(slot)
}

fn (mut runtime Runtime) zip_iterator_next_step_slot(slot int) !IteratorNextStep {
	if runtime.iterator_slots[slot].zip_executing {
		runtime.throw_type_error('Iterator.zip generator is already running')
		return IteratorNextStep{
			done: true
		}
	}
	runtime.iterator_slots[slot].zip_started = true
	runtime.iterator_slots[slot].zip_executing = true
	step := runtime.zip_iterator_next_step_active(slot)!
	runtime.iterator_slots[slot].zip_executing = false
	return step
}

fn (mut runtime Runtime) zip_iterator_next_step_active(slot int) !IteratorNextStep {
	if runtime.iterator_slots[slot].zip_entries.len == 0 || runtime.iterator_slots[slot].done {
		runtime.iterator_slots[slot].done = true
		return IteratorNextStep{
			done: true
		}
	}
	mut values := []Value{cap: runtime.iterator_slots[slot].zip_entries.len}
	mut all_done := true
	mut produced_value := false
	for index, entry in runtime.iterator_slots[slot].zip_entries {
		if entry.done {
			values << entry.padding
			continue
		}
		all_done = false
		step := runtime.iterator_step_value(IteratorDirectRecord{
			iterator: entry.iterator
			next:     entry.next
		})!
		runtime.iterator_slots[slot].zip_entries[index].next = step.next
		if runtime.throwing {
			runtime.iterator_slots[slot].done = true
			runtime.iterator_slots[slot].zip_entries[index].done = true
			runtime.iterator_zip_close_open_entries_for_completion(slot, index, true)
			return IteratorNextStep{
				done: true
			}
		}
		if step.done {
			runtime.iterator_slots[slot].zip_entries[index].done = true
			if runtime.iterator_slots[slot].zip_mode == 'shortest' {
				runtime.iterator_slots[slot].done = true
				runtime.iterator_zip_close_open_entries_for_completion(slot, index, false)
				return IteratorNextStep{
					done: true
				}
			}
			if runtime.iterator_slots[slot].zip_mode == 'strict' {
				runtime.zip_iterator_finish_strict(slot, produced_value, index)!
				return IteratorNextStep{
					done: true
				}
			}
			values << entry.padding
		} else {
			produced_value = true
			values << step.value
		}
	}
	if all_done || !produced_value {
		runtime.iterator_slots[slot].done = true
		return IteratorNextStep{
			done: true
		}
	}
	return IteratorNextStep{
		value: runtime.zip_result_value(slot, values)
	}
}

fn (mut runtime Runtime) zip_iterator_finish_strict(slot int, produced_value bool, done_index int) ! {
	runtime.iterator_slots[slot].done = true
	if produced_value {
		runtime.throw_type_error('Iterator.zip strict mode length mismatch')
		runtime.iterator_zip_close_open_entries_for_completion(slot, done_index, true)
		return
	}
	for index := done_index + 1; index < runtime.iterator_slots[slot].zip_entries.len; index++ {
		entry := runtime.iterator_slots[slot].zip_entries[index]
		if entry.done {
			continue
		}
		step := runtime.iterator_step_value(IteratorDirectRecord{
			iterator: entry.iterator
			next:     entry.next
		})!
		runtime.iterator_slots[slot].zip_entries[index].next = step.next
		if runtime.throwing {
			runtime.iterator_slots[slot].zip_entries[index].done = true
			runtime.iterator_zip_close_open_entries_for_completion(slot, index, true)
			return
		}
		runtime.iterator_slots[slot].zip_entries[index].done = step.done
		if !step.done {
			runtime.throw_type_error('Iterator.zip strict mode length mismatch')
			runtime.iterator_zip_close_open_entries_for_completion(slot, -1, true)
			return
		}
	}
}

fn (mut runtime Runtime) zip_result_value(slot int, values []Value) Value {
	if !runtime.iterator_slots[slot].zip_keyed {
		return runtime.array_value(values)
	}
	mut fields := map[string]Value{}
	for index, value in values {
		fields[property_key(runtime.iterator_slots[slot].zip_entries[index].key)] = value
	}
	return runtime.object_value_with_identity(object_value_with_hidden(fields, {
		null_prototype_object_key: bool_value(true)
	}, ''))
}

fn (mut runtime Runtime) call_zip_iterator_return_slot(slot int) !Value {
	runtime.validate_iterator_slot(slot)!
	if runtime.iterator_slots[slot].zip_executing {
		return runtime.throw_type_error('Iterator.zip generator is already running')
	}
	if runtime.iterator_slots[slot].done {
		return iterator_result(undefined_value(), true)
	}
	if runtime.iterator_slots[slot].zip_started {
		runtime.iterator_slots[slot].zip_executing = true
		runtime.iterator_zip_close_open_entries_for_completion(slot, -1, false)
		runtime.iterator_slots[slot].zip_executing = false
		runtime.iterator_slots[slot].done = true
		if runtime.throwing {
			return undefined_value()
		}
		return iterator_result(undefined_value(), true)
	}
	runtime.iterator_slots[slot].done = true
	runtime.iterator_zip_close_open_entries_for_completion(slot, -1, false)
	if runtime.throwing {
		return undefined_value()
	}
	return iterator_result(undefined_value(), true)
}

fn (mut runtime Runtime) iterator_close_record(record IteratorDirectRecord) ! {
	return_method := runtime.object_get_property_value(record.iterator, 'return')!
	if runtime.throwing || return_method.is_nullish() {
		return
	}
	if !is_callable(return_method) {
		runtime.throw_type_error('iterator return method is not callable')
		return
	}
	result :=
		runtime.call_callable_value_preserving_this_update(return_method, [], record.iterator)!
	if runtime.throwing {
		return
	}
	if !iterator_concat_is_object(result) {
		runtime.throw_type_error('iterator return result is not an object')
	}
}

fn (mut runtime Runtime) zip_iterator_remaining_items(slot int) ![]Value {
	mut items := []Value{}
	for {
		step := runtime.zip_iterator_next_step_slot(slot)!
		if runtime.throwing || step.done {
			return items
		}
		items << step.value
	}
	return items
}
