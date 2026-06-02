module veloscript_core

struct OwnProperty {
	exists       bool
	value        Value
	get          Value
	set          Value
	writable     bool
	enumerable   bool
	configurable bool
	accessor     bool
}

fn descriptor_value(descriptor Value, key string) Value {
	return descriptor.fields[key] or { descriptor.hidden[key] or { undefined_value() } }
}

fn object_own_property_descriptor_flags(base Value) (bool, bool) {
	return !base.frozen, !(base.sealed || base.frozen)
}
