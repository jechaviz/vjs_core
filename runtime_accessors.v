module veloscript_core

const accessor_get_prefix = '__veloscript_accessor_get__:'
const accessor_set_prefix = '__veloscript_accessor_set__:'

fn accessor_get_key(key string) string {
	return accessor_get_prefix + key
}

fn accessor_set_key(key string) string {
	return accessor_set_prefix + key
}

fn is_accessor_storage_key(key string) bool {
	return key.starts_with(accessor_get_prefix) || key.starts_with(accessor_set_prefix)
}

fn (mut runtime Runtime) object_get_property_value(base Value, key string) !Value {
	getter := object_property_lookup(base, accessor_get_key(key))
	if is_callable(getter) {
		return runtime.call_callable_value(getter, [], base)
	}
	return object_property_lookup(base, key)
}
