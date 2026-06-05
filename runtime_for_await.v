module veloscript_core

fn (mut runtime Runtime) eval_for_await_each_body(stmt Stmt, iterable Value) !Value {
	mut record := runtime.iterator_get_iterator(iterable)!
	if runtime.throwing {
		return undefined_value()
	}
	runtime.active_iterator_roots << record.iterator
	defer {
		runtime.active_iterator_roots.delete(runtime.active_iterator_roots.len - 1)
	}
	mut last := undefined_value()
	runtime.loop_depth++
	for {
		step := runtime.iterator_step_value(record)!
		record = IteratorDirectRecord{
			iterator: record.iterator
			next:     step.next
		}
		if runtime.throwing || step.done {
			break
		}
		value := runtime.await_value(step.value)!
		if runtime.throwing {
			runtime.iterator_close_record_preserving_throw(record)
			break
		}
		runtime.bind_for_each_value(stmt, value)!
		if runtime.throwing {
			runtime.iterator_close_record_preserving_throw(record)
			break
		}
		last = runtime.eval_block(stmt.body)!
		if runtime.returning || runtime.throwing {
			runtime.close_for_await_iterator_after_completion(record)!
			break
		}
		if runtime.breaking {
			runtime.iterator_close_record(record)!
			runtime.breaking = false
			break
		}
		if runtime.continuing {
			runtime.continuing = false
		}
	}
	runtime.loop_depth--
	return last
}

fn (mut runtime Runtime) close_for_await_iterator_after_completion(record IteratorDirectRecord) ! {
	if runtime.throwing {
		runtime.iterator_close_record_preserving_throw(record)
		return
	}
	runtime.iterator_close_record(record)!
}
