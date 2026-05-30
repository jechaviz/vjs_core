module veloscript_core

const typed_array_prototype_prefix = 'TypedArray.prototype.'

fn typed_array_intrinsic_constructor_hidden(prototype Value) map[string]Value {
	mut hidden :=
		function_with_metadata(global_native_function('TypedArray'), 'TypedArray', 0).hidden.clone()
	hidden['prototype'] = prototype
	return hidden
}

fn typed_array_intrinsic_constructor_reference() Value {
	return global_native_function('TypedArray').with_hidden_static_methods(typed_array_intrinsic_constructor_hidden(builtin_typed_array_intrinsic_prototype_reference()))
}

fn builtin_typed_array_intrinsic_prototype_reference() Value {
	return builtin_object_with_identity({}, {}, 'TypedArray.prototype', 'TypedArray.prototype')
}

fn builtin_typed_array_intrinsic_prototype_object() Value {
	return builtin_object_with_prototype_identity({}, {
		'constructor': typed_array_intrinsic_constructor_reference()
		'copyWithin':  typed_array_prototype_method('copyWithin', 2)
		'fill':        typed_array_prototype_method('fill', 1)
		'reverse':     typed_array_prototype_method('reverse', 0)
		'sort':        typed_array_prototype_method('sort', 1)
		'toReversed':  typed_array_prototype_method('toReversed', 0)
		'toSorted':    typed_array_prototype_method('toSorted', 1)
		'with':        typed_array_prototype_method('with', 2)
	}, builtin_object_prototype_object(), 'TypedArray.prototype', 'TypedArray.prototype')
}

fn typed_array_prototype_method(name string, length int) Value {
	return function_with_metadata(native_function_value('${typed_array_prototype_prefix}${name}', 0),
		name, length)
}

fn typed_array_prototype_member_value(name string) Value {
	return match name {
		'copyWithin' { typed_array_prototype_method('copyWithin', 2) }
		'fill' { typed_array_prototype_method('fill', 1) }
		'reverse' { typed_array_prototype_method('reverse', 0) }
		'sort' { typed_array_prototype_method('sort', 1) }
		'toReversed' { typed_array_prototype_method('toReversed', 0) }
		'toSorted' { typed_array_prototype_method('toSorted', 1) }
		'with' { typed_array_prototype_method('with', 2) }
		else { undefined_value() }
	}
}

fn is_typed_array_prototype_native(name string) bool {
	return name.starts_with(typed_array_prototype_prefix)
}

fn typed_array_prototype_native_name(name string) string {
	return name.all_after(typed_array_prototype_prefix)
}

fn (mut runtime Runtime) call_typed_array_prototype_native_values(name string, receiver Value, values []Value) !Value {
	if !is_typed_array_value(receiver) {
		return runtime.throw_type_error('TypedArray.prototype.${name} receiver is not a TypedArray')
	}
	return match name {
		'copyWithin' { runtime.typed_array_copy_within_values(receiver, values)! }
		'fill' { runtime.typed_array_fill_values(receiver, values)! }
		'reverse' { runtime.typed_array_reverse_values(receiver)! }
		'sort' { runtime.typed_array_sort_values(receiver, values)! }
		'toReversed' { runtime.typed_array_to_reversed_values(receiver)! }
		'toSorted' { runtime.typed_array_to_sorted_values(receiver, values)! }
		'with' { runtime.typed_array_with_values(receiver, values)! }
		else { error('unsupported TypedArray.prototype.${name}') }
	}
}
