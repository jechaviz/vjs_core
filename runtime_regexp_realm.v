module veloscript_core

const regexp_realm_key = '__veloscript_regexp_realm'
const regexp_default_realm = 'default'
const regexp_other_realm = 'other'

fn regexp_realm(base Value) string {
	marker := base.hidden[regexp_realm_key] or { return regexp_default_realm }
	if marker.kind == .str {
		return marker.text
	}
	return regexp_default_realm
}

fn regexp_with_realm(base Value, realm string) Value {
	mut hidden := base.hidden.clone()
	if realm == regexp_default_realm {
		hidden.delete(regexp_realm_key)
	} else {
		hidden[regexp_realm_key] = string_value(realm)
	}
	return value_with_own_properties(base, base.fields, hidden)
}

fn regexp_prototype_native_realm(name string) string {
	if name.starts_with('OtherRealm.RegExp.prototype.') {
		return regexp_other_realm
	}
	return regexp_default_realm
}

fn regexp_native_realm_matches(func Value, receiver Value) bool {
	return regexp_prototype_native_realm(func.text) == regexp_realm(receiver)
}

fn other_realm_regexp_constructor() Value {
	mut ctor := function_with_metadata(native_function_value('OtherRealm.RegExp', 0), 'RegExp', 1)
	mut hidden := ctor.hidden.clone()
	hidden['escape'] = regexp_escape_static_function()
	hidden['prototype'] = object_value_with_hidden({}, {
		'compile': regexp_prototype_native_function_for_realm(regexp_other_realm, 'compile', 2)
	}, 'RegExp')
	ctor = ctor.with_hidden_static_methods(hidden)
	return ctor
}

fn (mut runtime Runtime) other_realm_regexp_value(values []Value) !Value {
	return regexp_with_realm(runtime.regexp_constructor_runtime_values(values)!, regexp_other_realm)
}
