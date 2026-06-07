module veloscript_core

fn (mut runtime Runtime) proxy_value_with_identity(value Value) Value {
	if value.kind != .proxy {
		return value
	}
	if object_identity(value) != none {
		return value
	}
	id := runtime.runtime_identity('proxy', runtime.proxy_next_id)
	runtime.proxy_next_id++
	mut hidden := value.hidden.clone()
	hidden[object_identity_key] = string_value('object:Proxy:${id}')
	return value_with_own_properties(value, value.fields, hidden)
}

fn (mut runtime Runtime) proxy_value_preserve_identity(base Value, value Value) Value {
	if value.kind != .proxy {
		return value
	}
	id := object_identity(base) or { return runtime.proxy_value_with_identity(value) }
	mut hidden := value.hidden.clone()
	hidden[object_identity_key] = string_value(id)
	result := value_with_own_properties(value, value.fields, hidden)
	runtime.sync_identity_aliases(base, result)
	return result
}

fn (mut runtime Runtime) proxy_value_with_updated_target(base Value, target Value) Value {
	updated_target := runtime.proxy_target_preserve_identity(proxy_target(base), target)
	return runtime.proxy_value_preserve_identity(base,
		proxy_value_with_target(base, updated_target))
}

fn (mut runtime Runtime) proxy_target_preserve_identity(base Value, target Value) Value {
	if base.kind == .object && target.kind == .object {
		return runtime.object_value_preserve_identity(base, target)
	}
	if base.kind == .date && target.kind == .date {
		return runtime.date_value_preserve_identity(base, target)
	}
	if base.kind == .regexp && target.kind == .regexp {
		return runtime.regexp_value_preserve_identity(base, target)
	}
	runtime.sync_identity_aliases(base, target)
	return target
}

fn (mut runtime Runtime) proxy_constructor_runtime_values(values []Value) !Value {
	return runtime.proxy_value_with_identity(proxy_constructor_values(values)!)
}
