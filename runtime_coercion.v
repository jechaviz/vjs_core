module veloscript_core

fn (mut runtime Runtime) to_number_value(value Value) !f64 {
	if value.kind == .object {
		method := object_property_lookup(value, 'valueOf')
		if is_callable(method) {
			return to_number(runtime.call_callable_value(method, [], value)!)
		}
	}
	return to_number(value)
}
