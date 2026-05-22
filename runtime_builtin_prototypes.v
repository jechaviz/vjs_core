module veloscript_core

fn builtin_function_object() Value {
	return global_native_function('Function').with_hidden_static_methods({
		'prototype': builtin_function_prototype_object()
	})
}

fn builtin_function_prototype_object() Value {
	return object_value_with_hidden({}, {
		'call':     function_member_value('call')
		'apply':    function_member_value('apply')
		'bind':     function_member_value('bind')
		'toString': function_member_value('toString')
	}, 'Function')
}

fn builtin_array_prototype_object() Value {
	return object_value_with_hidden({}, {
		'includes': array_prototype_native_function('includes', 1)
		'join':     array_prototype_native_function('join', 1)
		'map':      array_prototype_native_function('map', 1)
		'push':     array_prototype_native_function('push', 1)
	}, 'Array')
}

fn array_prototype_member_value(name string) Value {
	return match name {
		'includes' { array_prototype_native_function('includes', 1) }
		'join' { array_prototype_native_function('join', 1) }
		'map' { array_prototype_native_function('map', 1) }
		'push' { array_prototype_native_function('push', 1) }
		else { undefined_value() }
	}
}

fn array_prototype_native_function(name string, length int) Value {
	return function_with_metadata(native_function_value('Array.prototype.${name}', 0), name,
		length)
}

fn builtin_object_prototype_object() Value {
	return object_value_with_hidden({}, {
		'hasOwnProperty':       object_prototype_native_function('hasOwnProperty', 1)
		'isPrototypeOf':        object_prototype_native_function('isPrototypeOf', 1)
		'propertyIsEnumerable': object_prototype_native_function('propertyIsEnumerable', 1)
		'toLocaleString':       object_prototype_native_function('toLocaleString', 0)
		'toString':             object_prototype_native_function('toString', 0)
		'valueOf':              object_prototype_native_function('valueOf', 0)
	}, 'Object')
}

fn object_prototype_native_function(name string, length int) Value {
	return function_with_metadata(native_function_value('Object.prototype.${name}', 0), name,
		length)
}

fn is_function_prototype_native(name string) bool {
	return name.starts_with('Function.prototype.')
}

fn is_array_prototype_native(name string) bool {
	return name.starts_with('Array.prototype.')
}

fn is_object_prototype_native(name string) bool {
	return name.starts_with('Object.prototype.')
}
