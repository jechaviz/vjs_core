module veloscript_core

fn class_instance_super(parent Value) Value {
	if prototype := class_native_super_prototype(parent) {
		return prototype
	}
	return object_value(parent.methods)
}

fn (mut runtime Runtime) class_derived_prototype(parent Value) !Value {
	if prototype := class_native_super_prototype(parent) {
		return class_prototype_with_parent(prototype)
	}
	prototype := runtime.object_get_property_value(parent, 'prototype')!
	if prototype.kind == .null || is_object_like_prototype(prototype) {
		return class_prototype_with_parent(prototype)
	}
	return runtime.throw_type_error('parent prototype is not an object or null')
}

fn class_prototype_with_parent(prototype Value) Value {
	if prototype.kind == .null {
		return object_value_with_hidden({}, {
			null_prototype_object_key: bool_value(true)
		}, '')
	}
	return object_value_with_prototype({}, {}, prototype, '')
}

fn class_native_super_prototype(parent Value) ?Value {
	if parent.kind == .native_func
		&& (is_typed_array_native(parent.text) || is_array_buffer_native(parent.text)
		|| parent.text == 'Global.Iterator' || parent.text == 'Global.RegExp'
		|| (parent.text.starts_with('Global.')
		&& is_error_constructor(parent.text.all_after('Global.')))
		|| is_temporal_native_constructor(parent.text)
		|| parent.text == 'Global.DisposableStack'
		|| parent.text == 'Global.AsyncDisposableStack') {
		prototype := object_property_lookup(parent, 'prototype')
		if is_object_like_prototype(prototype) {
			return prototype
		}
	}
	return none
}

fn function_value_with_class_prototype(value Value, prototype Value) Value {
	mut hidden := value.hidden.clone()
	hidden['prototype'] = prototype
	return value.with_hidden_static_methods(hidden)
}

fn function_value_with_static_super(value Value, parent Value) Value {
	if !is_object_like_prototype(parent) {
		return value
	}
	mut hidden := value.hidden.clone()
	hidden[object_prototype_storage_key] = parent
	return Value{
		...value
		hidden:    hidden
		has_proto: true
	}
}

fn constructor_extends_native_iterator(constructor Value) bool {
	if constructor.kind != .func {
		return false
	}
	native_super := constructor.closure[class_native_super_key] or { return false }
	if native_super.kind == .native_func && native_super.text == 'Global.Iterator' {
		return true
	}
	return constructor_extends_native_iterator(native_super)
}
