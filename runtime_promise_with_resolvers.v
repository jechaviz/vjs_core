module veloscript_core

fn (mut runtime Runtime) promise_with_resolvers(constructor Value) !Value {
	capability := runtime.new_promise_capability(constructor)!
	if runtime.throwing {
		return undefined_value()
	}
	prototype := runtime.current_constructor_prototype('Object', builtin_object_prototype_object())
	return runtime.object_value_with_identity(object_value_with_prototype({
		'promise': capability.promise
		'resolve': capability.resolve
		'reject':  capability.reject
	}, {}, prototype, 'Promise.withResolvers'))
}
