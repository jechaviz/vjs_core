module veloscript_core

fn (mut runtime Runtime) clear_last_call_function_update() {
	runtime.last_call_function_updated = false
	runtime.last_call_function_value = undefined_value()
}

fn (mut runtime Runtime) clear_last_call_this_update() {
	runtime.last_call_this_updated = false
	runtime.last_call_this_value = undefined_value()
}
