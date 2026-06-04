module veloscript_core

fn (mut runtime Runtime) eval_test262_script_source_text(source string) !Value {
	saved_updated := runtime.last_call_this_updated
	saved_value := runtime.last_call_this_value
	runtime.last_call_this_updated = false
	runtime.last_call_this_value = undefined_value()
	result := runtime.eval_script_source_text(source) or {
		runtime.last_call_this_updated = saved_updated
		runtime.last_call_this_value = saved_value
		return err
	}
	runtime.last_call_this_updated = saved_updated
	runtime.last_call_this_value = saved_value
	return result
}
