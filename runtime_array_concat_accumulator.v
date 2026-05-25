module veloscript_core

fn (mut acc ArrayConcatAccumulator) append_value(value Value) {
	if acc.length == acc.items.len {
		acc.items << value
	} else {
		acc.fields[acc.length.str()] = value
	}
	acc.length++
}

fn (mut acc ArrayConcatAccumulator) append_hole() {
	acc.length++
}

fn (acc ArrayConcatAccumulator) array_value() Value {
	base := array_value_owned(acc.items)
	with_fields := value_with_own_properties(base, acc.fields, base.hidden)
	return array_value_preserve_metadata_with_length(with_fields, acc.items, acc.length)
}

fn (runtime Runtime) array_concat_has_property(value Value, key string) bool {
	if has_property(value, key) {
		return true
	}
	if _ := string_object_virtual_property(value, key) {
		return true
	}
	if value.kind == .array {
		return runtime.current_array_prototype_property(key).kind != .undefined
			|| runtime.current_object_prototype_property(key).kind != .undefined
	}
	if value.kind in [.func, .native_func] {
		return runtime.current_function_prototype_member(key).kind != .undefined
	}
	if value.kind == .regexp {
		return runtime.current_regexp_prototype_property(key).kind != .undefined
	}
	if value.kind == .object {
		return runtime.current_object_prototype_property(key).kind != .undefined
	}
	return false
}
