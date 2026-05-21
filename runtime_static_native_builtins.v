module veloscript_core

fn is_static_native_function(name string) bool {
	return name.starts_with('Math.') || name.starts_with('Number.') || name.starts_with('Object.')
}

fn (mut runtime Runtime) call_static_native_function_values(name string, args []Value) !Value {
	if name.starts_with('Math.') {
		return call_math_values(name.all_after('Math.'), args)
	}
	if name.starts_with('Number.') {
		return call_number_static_values(name.all_after('Number.'), args)
	}
	if name.starts_with('Object.') {
		return call_object_static_values(name.all_after('Object.'), args)
	}
	return error('unsupported static native function ${name}')
}
