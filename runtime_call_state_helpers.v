module veloscript_core

fn (mut runtime Runtime) clear_last_call_function_update() {
	runtime.last_call_function_updated = false
	runtime.last_call_function_value = undefined_value()
}

fn (mut runtime Runtime) clear_last_call_this_update() {
	runtime.last_call_this_updated = false
	runtime.last_call_this_value = undefined_value()
}

fn native_call_updates_first_argument(target Value) bool {
	return target.kind == .native_func && target.text.starts_with('Atomics.')
		&& atomics_writes(target.text.all_after('Atomics.'))
}
