module veloscript_core

fn (mut runtime Runtime) promise_with_resolvers() Value {
	slot := runtime.add_pending_promise_slot()
	return object_value({
		'promise': promise_value(slot)
		'resolve': native_function_value(promise_resolve_native, slot)
		'reject':  native_function_value(promise_reject_native, slot)
	})
}
