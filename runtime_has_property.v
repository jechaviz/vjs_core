module veloscript_core

fn (mut runtime Runtime) has_property_runtime(base Value, key string) !bool {
	if base.kind == .proxy {
		return runtime.proxy_has(base, key)!
	}
	if is_typed_array_value(base) {
		return runtime.typed_array_has_property(base, key)!
	}
	return runtime.ordinary_has_property_runtime(base, key)
}

fn (mut runtime Runtime) ordinary_has_property_runtime(base Value, key string) !bool {
	if has_own_property(base, key) {
		return true
	}
	if prototype := runtime.live_stored_prototype(base) {
		return runtime.has_property_runtime(prototype, key)!
	}
	if base.kind in [.object, .array, .func, .native_func, .date] {
		if key in base.proto_fields || key in base.proto_hidden {
			return true
		}
		if accessor_get_key(key) in base.proto_hidden || accessor_set_key(key) in base.proto_hidden {
			return true
		}
	}
	return false
}
