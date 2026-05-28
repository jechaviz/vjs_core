module veloscript_core

fn (runtime Runtime) array_like_has_property(receiver Value, key string) bool {
	if is_typed_array_value(receiver) && is_array_index_property_key(key) {
		index := int(key.i64())
		return index >= 0 && index < runtime.typed_array_current_length(receiver)
	}
	if receiver.kind == .array {
		if has_own_property(receiver, key) {
			return true
		}
		prototype := object_prototype_value(receiver)
		if prototype.kind == .proxy && has_property(proxy_target(prototype), key) {
			return true
		}
		if has_property(receiver, key) {
			return true
		}
		if has_own_property(runtime.current_array_prototype(), key) {
			return true
		}
		object_prototype := runtime.current_constructor_prototype('Object',
			builtin_object_prototype_object())
		return stored_own_property_exists(object_prototype, key)
	}
	if has_property(receiver, key) {
		return true
	}
	if array_like_string_object_index_exists(receiver, key) {
		return true
	}
	if receiver.kind == .str && array_like_string_index_exists(receiver.text, key) {
		return true
	}
	if prototype := runtime.array_like_primitive_prototype(receiver) {
		return stored_own_property_exists(prototype, key)
	}
	if receiver.kind in [.object, .func, .native_func, .date] {
		return stored_own_property_exists(runtime.current_constructor_prototype('Object',
			builtin_object_prototype_object()), key)
	}
	return false
}

fn (mut runtime Runtime) array_like_index_value(receiver Value, index int) !Value {
	if is_typed_array_value(receiver) {
		return runtime.typed_array_current_index_value(receiver, index)
	}
	if receiver.kind == .proxy {
		return runtime.proxy_get(receiver, index.str())
	}
	if receiver.kind == .array {
		return runtime.array_like_array_index_value(receiver, index)
	}
	if receiver.kind == .object || receiver.kind == .func || receiver.kind == .native_func
		|| receiver.kind == .date {
		return runtime.array_like_object_index_value(receiver, index)
	}
	if receiver.kind == .str {
		item := runtime.read_index(receiver, number_value(index))!
		if item.kind != .undefined {
			return item
		}
	}
	if prototype := runtime.array_like_primitive_prototype(receiver) {
		return object_property_lookup(prototype, index.str())
	}
	return runtime.read_index(receiver, number_value(index))!
}

fn (mut runtime Runtime) array_like_index_number_value(receiver Value, index f64) !Value {
	if index >= 0 && index <= f64(max_host_index_integer) {
		return runtime.array_like_index_value(receiver, int(index))
	}
	key := trim_number(index)
	if receiver.kind == .proxy {
		return runtime.proxy_get(receiver, key)
	}
	if receiver.kind == .array {
		return runtime.object_get_property_value(receiver, key)
	}
	if receiver.kind in [.object, .func, .native_func, .date] {
		return runtime.object_get_property_value(receiver, key)
	}
	return undefined_value()
}

fn (mut runtime Runtime) array_like_array_index_value(receiver Value, index int) !Value {
	key := index.str()
	if has_own_property(receiver, key) {
		return runtime.object_get_property_value(receiver, key)
	}
	if source := array_concat_view_source(receiver) {
		if index >= array_logical_length(receiver) {
			return undefined_value()
		}
		return runtime.array_like_index_value(source, index)
	}
	prototype := runtime.current_array_prototype()
	if has_own_property(prototype, key) {
		return runtime.object_get_property_value(prototype, key)
	}
	return runtime.current_object_prototype_property_value(key, receiver)!
}

fn (mut runtime Runtime) array_like_object_index_value(receiver Value, index int) !Value {
	key := index.str()
	if has_own_property(receiver, key) {
		return runtime.object_get_property_value(receiver, key)
	}
	prototype := runtime.current_constructor_prototype('Object', builtin_object_prototype_object())
	if stored_own_property_exists(prototype, key) {
		return runtime.object_get_property_value(prototype, key)
	}
	return runtime.object_get_property_value(receiver, key)
}

fn (runtime Runtime) array_like_primitive_prototype(receiver Value) ?Value {
	return match receiver.kind {
		.boolean {
			runtime.current_constructor_prototype('Boolean', builtin_boolean_prototype_object())
		}
		.number {
			runtime.current_constructor_prototype('Number', builtin_number_prototype_object())
		}
		.str {
			runtime.current_constructor_prototype('String', builtin_string_prototype_object())
		}
		else {
			none
		}
	}
}

fn array_like_string_index_exists(text string, key string) bool {
	if !is_array_index_property_key(key) {
		return false
	}
	index := int(key.i64())
	return index >= 0 && index < text.len
}

fn array_like_string_object_index_exists(receiver Value, key string) bool {
	if receiver.kind != .object || receiver.text != 'String' {
		return false
	}
	inner := object_property_lookup(receiver, 'value')
	if inner.kind != .str {
		return false
	}
	return array_like_string_index_exists(inner.text, key)
}

fn array_like_sparse_indices(receiver Value, length_number f64) []int {
	mut seen := map[int]bool{}
	if receiver.kind == .array {
		for index in 0 .. min_int(receiver.items.len, int(length_number)) {
			if !array_index_is_hole(receiver, index) {
				seen[index] = true
			}
		}
	}
	collect_sparse_index_keys(receiver.fields, length_number, mut seen)
	collect_sparse_index_keys(receiver.hidden, length_number, mut seen)
	collect_sparse_index_keys(receiver.proto_fields, length_number, mut seen)
	collect_sparse_index_keys(receiver.proto_hidden, length_number, mut seen)
	mut indices := seen.keys()
	indices.sort()
	return indices
}

fn array_like_sparse_next_index(receiver Value, after int, length_number f64) ?int {
	mut next := -1
	if receiver.kind == .array {
		for index in 0 .. min_int(receiver.items.len, int(length_number)) {
			if index > after && !array_index_is_hole(receiver, index)
				&& (next == -1 || index < next) {
				next = index
			}
		}
	}
	next = sparse_next_index_from_keys(receiver.fields, after, length_number, next)
	next = sparse_next_index_from_keys(receiver.hidden, after, length_number, next)
	next = sparse_next_index_from_keys(receiver.proto_fields, after, length_number, next)
	next = sparse_next_index_from_keys(receiver.proto_hidden, after, length_number, next)
	if next == -1 {
		return none
	}
	return next
}

fn collect_sparse_index_keys(values map[string]Value, length_number f64, mut seen map[int]bool) {
	for key in values.keys() {
		if !decimal_index_key_in_range(key, 0.0, length_number) {
			continue
		}
		seen[int(key.i64())] = true
	}
}

fn sparse_next_index_from_keys(values map[string]Value, after int, length_number f64, current int) int {
	mut next := current
	for key in values.keys() {
		if !decimal_index_key_in_range(key, f64(after + 1), length_number) {
			continue
		}
		index := int(key.i64())
		if next == -1 || index < next {
			next = index
		}
	}
	return next
}
