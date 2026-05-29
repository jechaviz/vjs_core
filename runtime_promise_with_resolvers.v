module veloscript_core

fn (mut runtime Runtime) promise_with_resolvers(constructor Value) !Value {
	capability := runtime.new_promise_capability(constructor)!
	if runtime.throwing {
		return undefined_value()
	}
	return object_value({
		'promise': capability.promise
		'resolve': capability.resolve
		'reject':  capability.reject
	})
}
