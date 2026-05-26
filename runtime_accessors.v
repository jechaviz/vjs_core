module veloscript_core

const accessor_get_prefix = '__veloscript_accessor_get__:'
const accessor_set_prefix = '__veloscript_accessor_set__:'

fn accessor_get_key(key string) string {
	return accessor_get_prefix + key
}

fn accessor_set_key(key string) string {
	return accessor_set_prefix + key
}

fn accessor_visible_key(key string) string {
	if key.starts_with(accessor_get_prefix) {
		return key[accessor_get_prefix.len..]
	}
	if key.starts_with(accessor_set_prefix) {
		return key[accessor_set_prefix.len..]
	}
	return key
}

fn is_accessor_storage_key(key string) bool {
	return key.starts_with(accessor_get_prefix) || key.starts_with(accessor_set_prefix)
}

fn (mut runtime Runtime) object_get_property_value(base Value, key string) !Value {
	if base.kind == .proxy {
		return runtime.proxy_get(base, key)
	}
	if value := own_data_property_value(base, key) {
		return value
	}
	getter := object_property_lookup(base, accessor_get_key(key))
	if is_callable(getter) {
		return runtime.call_callable_value(getter, [], base)
	}
	value := object_property_lookup(base, key)
	if value.kind == .undefined && has_own_property(base, key) {
		return value
	}
	if value.kind == .undefined && base.kind in [.func, .native_func] {
		return runtime.current_function_prototype_member(key)
	}
	if value.kind == .undefined && base.kind == .regexp {
		return runtime.current_regexp_prototype_property(key)
	}
	if value.kind == .undefined && base.kind == .array {
		array_prototype_value := runtime.current_array_prototype_property(key)
		if array_prototype_value.kind != .undefined {
			return array_prototype_value
		}
	}
	if value.kind == .undefined && base.kind in [.object, .array] {
		return runtime.current_object_prototype_property(key)
	}
	return value
}

fn (mut runtime Runtime) object_get_property_value_with_receiver(base Value, key string, receiver Value) !Value {
	if base.kind == .proxy {
		return runtime.proxy_get(base, key)
	}
	if value := own_data_property_value(base, key) {
		return value
	}
	getter := object_property_lookup(base, accessor_get_key(key))
	if is_callable(getter) {
		return runtime.call_callable_value(getter, [], receiver)
	}
	value := object_property_lookup(base, key)
	if value.kind == .undefined && has_own_property(base, key) {
		return value
	}
	if value.kind == .undefined && base.kind in [.func, .native_func] {
		return runtime.current_function_prototype_member(key)
	}
	if value.kind == .undefined && base.kind == .regexp {
		return runtime.current_regexp_prototype_property(key)
	}
	if value.kind == .undefined && base.kind == .array {
		array_prototype_value := runtime.current_array_prototype_property(key)
		if array_prototype_value.kind != .undefined {
			return array_prototype_value
		}
	}
	if value.kind == .undefined && base.kind in [.object, .array] {
		return runtime.current_object_prototype_property(key)
	}
	return value
}

fn own_data_property_value(base Value, key string) ?Value {
	if base.kind == .array && is_array_index_property_key(key) {
		index := int(key.i64())
		has_own_accessor := accessor_get_key(key) in base.hidden
			|| accessor_set_key(key) in base.hidden
		if !has_own_accessor && array_index_is_materialized(base, index) {
			return base.items[index]
		}
	}
	if value := base.fields[key] {
		return value
	}
	if value := base.hidden[key] {
		return value
	}
	return none
}

fn (mut runtime Runtime) object_set_property_value(base Value, key string, value Value) !bool {
	setter := object_property_lookup(base, accessor_set_key(key))
	if is_callable(setter) {
		runtime.call_callable_value(setter, [value], base)!
		return true
	}
	getter := object_property_lookup(base, accessor_get_key(key))
	return getter.kind != .undefined
}

fn (mut runtime Runtime) object_set_property_value_with_receiver(base Value, key string, value Value, receiver Value) !bool {
	setter := object_property_lookup(base, accessor_set_key(key))
	if is_callable(setter) {
		runtime.call_callable_value(setter, [value], receiver)!
		return true
	}
	getter := object_property_lookup(base, accessor_get_key(key))
	return getter.kind != .undefined
}
