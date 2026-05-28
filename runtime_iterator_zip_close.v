module veloscript_core

fn (mut runtime Runtime) iterator_zip_close_open_entries_for_completion(slot int, skip_index int, initial_throw bool) {
	mut throwing_completion := initial_throw || runtime.throwing
	mut completion_value := runtime.throw_value
	for index := runtime.iterator_slots[slot].zip_entries.len - 1; index >= 0; index-- {
		if index == skip_index || runtime.iterator_slots[slot].zip_entries[index].done {
			continue
		}
		entry := runtime.iterator_slots[slot].zip_entries[index]
		runtime.iterator_slots[slot].zip_entries[index].done = true
		if throwing_completion {
			runtime.throwing = false
			runtime.throw_value = undefined_value()
		}
		runtime.iterator_close_record(IteratorDirectRecord{
			iterator: entry.iterator
			next:     entry.next
		}) or {}
		if throwing_completion {
			runtime.throwing = true
			runtime.throw_value = completion_value
			continue
		}
		if runtime.throwing {
			throwing_completion = true
			completion_value = runtime.throw_value
		}
	}
	if throwing_completion {
		runtime.throwing = true
		runtime.throw_value = completion_value
	}
}

fn (mut runtime Runtime) iterator_close_record_preserving_throw(record IteratorDirectRecord) {
	if !runtime.throwing {
		return
	}
	original_throw := runtime.throw_value
	runtime.throwing = false
	runtime.throw_value = undefined_value()
	runtime.iterator_close_record(record) or {}
	runtime.throwing = true
	runtime.throw_value = original_throw
}
