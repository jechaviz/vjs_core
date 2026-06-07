module veloscript_core

struct GeneratorDelegateStep {
	yielded   bool
	completed bool
	value     Value
}

fn (mut runtime Runtime) yield_generator_return_delegate_expr(mut slot GeneratorSlot, has_closure bool, saved GeneratorControl, expr Expr) !Value {
	source := if expr.args.len > 0 { runtime.eval_expr(expr.args[0])! } else { undefined_value() }
	runtime.start_generator_delegate(mut slot, source)!
	if runtime.throwing {
		if completion := runtime.generator_completion_value(mut slot, has_closure, saved) {
			return completion
		}
		return undefined_value()
	}
	slot.pending_return_delegate = true
	return runtime.resume_generator_return_delegate(mut slot, has_closure, saved)!
}

fn (mut runtime Runtime) resume_generator_return_delegate(mut slot GeneratorSlot, has_closure bool, saved GeneratorControl) !Value {
	for {
		if slot.delegate_active {
			step := runtime.generator_delegate_next(mut slot)!
			if runtime.throwing {
				slot.pending_return_delegate = false
				if completion := runtime.generator_completion_value(mut slot, has_closure, saved) {
					return completion
				}
				return undefined_value()
			}
			if step.yielded {
				return runtime.yield_generator_value(mut slot, has_closure, saved, step.value)
			}
			if step.completed {
				return runtime.complete_generator_return_delegate(mut slot, has_closure, saved,
					step.value)
			}
			continue
		}
		if slot.delegate_at < slot.delegate.len {
			value := slot.delegate[slot.delegate_at]
			slot.delegate_at++
			return runtime.yield_generator_value(mut slot, has_closure, saved, value)
		}
		if slot.delegate.len > 0 {
			slot.delegate = []Value{}
			slot.delegate_at = 0
		}
		return runtime.complete_generator_return_delegate(mut slot, has_closure, saved,
			undefined_value())
	}
	return runtime.complete_generator_return_delegate(mut slot, has_closure, saved,
		undefined_value())
}

fn (mut runtime Runtime) complete_generator_return_delegate(mut slot GeneratorSlot, has_closure bool, saved GeneratorControl, value Value) Value {
	slot.pending_return_delegate = false
	slot.done = true
	clear_generator_delegate(mut slot)
	runtime.persist_generator_scopes(mut slot)
	runtime.leave_generator_scopes(has_closure)
	runtime.restore_generator_control(saved, false)
	return iterator_result(value, true)
}

fn complete_suspended_generator_return_delegate(mut slot GeneratorSlot, value Value) Value {
	slot.pending_return_delegate = false
	slot.done = true
	clear_generator_delegate(mut slot)
	return iterator_result(value, true)
}

fn (mut runtime Runtime) start_generator_delegate(mut slot GeneratorSlot, source Value) ! {
	clear_generator_delegate(mut slot)
	if source.kind in [.array, .str, .set, .map] {
		slot.delegate = runtime.iterable_items_value(source)!
		return
	}
	if source.kind == .object || source.kind == .func || source.kind == .native_func {
		iterator_method := object_property_lookup(source, property_key(symbol_iterator_value()))
		if is_callable(iterator_method) {
			iterator := runtime.call_callable_value_preserving_this_update(iterator_method, [],
				source)!
			if runtime.throwing {
				return
			}
			if iterator.kind != .object {
				runtime.throw_type_error('iterator is not an object')
				return
			}
			slot.delegate_iterator = iterator
			slot.delegate_active = true
			return
		}
	}
	slot.delegate = runtime.iterable_items_value(source)!
}

fn (mut runtime Runtime) generator_delegate_next(mut slot GeneratorSlot) !GeneratorDelegateStep {
	next := object_property_lookup(slot.delegate_iterator, 'next')
	if !is_callable(next) {
		runtime.throw_type_error('iterator next method is not callable')
		slot.delegate_active = false
		return GeneratorDelegateStep{}
	}
	result, updated_iterator := runtime.call_callable_value_with_this_result(next, [],
		slot.delegate_iterator)!
	slot.delegate_iterator = updated_iterator
	runtime.sync_last_call_function_closure_to_live_bindings()
	if runtime.last_call_function_updated {
		slot.delegate_iterator = runtime.generator_iterator_with_updated_next(slot.delegate_iterator,
			runtime.last_call_function_value)
	}
	if runtime.throwing {
		slot.delegate_active = false
		return GeneratorDelegateStep{}
	}
	if result.kind != .object {
		runtime.throw_type_error('iterator next result is not an object')
		slot.delegate_active = false
		return GeneratorDelegateStep{}
	}
	if object_property_lookup(result, 'done').truthy() {
		value := object_property_lookup(result, 'value')
		slot.delegate_active = false
		slot.delegate_iterator = undefined_value()
		return GeneratorDelegateStep{
			completed: true
			value:     value
		}
	}
	return GeneratorDelegateStep{
		yielded: true
		value:   object_property_lookup(result, 'value')
	}
}

fn (mut runtime Runtime) generator_iterator_with_updated_next(iterator Value, next Value) Value {
	mut fields := iterator.fields.clone()
	mut hidden := iterator.hidden.clone()
	if _ := hidden['next'] {
		hidden['next'] = next
	} else {
		fields['next'] = next
	}
	updated := value_with_own_properties(iterator, fields, hidden)
	return runtime.object_value_preserve_identity(iterator, updated)
}

fn clear_generator_delegate(mut slot GeneratorSlot) {
	slot.delegate = []Value{}
	slot.delegate_at = 0
	slot.delegate_iterator = undefined_value()
	slot.delegate_active = false
}
