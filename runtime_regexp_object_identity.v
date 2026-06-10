module veloscript_core

fn (mut runtime Runtime) regexp_value_with_identity(value Value) Value {
	if value.kind != .regexp {
		return value
	}
	if object_identity(value) != none {
		return value
	}
	id := runtime.runtime_identity('regexp', runtime.regexp_next_id)
	runtime.regexp_next_id++
	mut hidden := value.hidden.clone()
	hidden[object_identity_key] = string_value('object:RegExp:${id}')
	return value_with_own_properties(value, value.fields, hidden)
}

fn (mut runtime Runtime) regexp_value_preserve_identity(base Value, value Value) Value {
	if value.kind != .regexp {
		return value
	}
	id := object_identity(base) or { return runtime.regexp_value_with_identity(value) }
	mut hidden := value.hidden.clone()
	hidden[object_identity_key] = string_value(id)
	result := value_with_own_properties(value, value.fields, hidden)
	runtime.sync_identity_aliases(base, result)
	return result
}

fn (mut runtime Runtime) regexp_constructor_runtime_values(values []Value) !Value {
	compiled := regexp_constructor_values(values)!
	if regexp_pattern_has_syntax_error(compiled.text, compiled.flags) {
		return runtime.throw_syntax_error('invalid RegExp pattern')
	}
	compile_regexp(compiled) or { return runtime.throw_syntax_error(err.msg()) }
	return runtime.regexp_value_with_identity(compiled)
}

fn (mut runtime Runtime) regexp_call_runtime_values(values []Value) !Value {
	if values.len > 0 && values[0].kind == .regexp
		&& (values.len == 1 || values[1].kind == .undefined) {
		return values[0]
	}
	return runtime.regexp_constructor_runtime_values(values)
}
