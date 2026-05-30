module veloscript_core

fn (runtime Runtime) array_like_has_property(receiver Value, key string) bool {
	if is_typed_array_value(receiver) && is_array_index_property_key(key) {
		index := int(key.i64())
		return index >= 0 && index < runtime.typed_array_current_length(receiver)
	}
	if is_typed_array_value(receiver) {
		if has_own_property(receiver, key) {
			return true
		}
		if typed_array_instance_has_prototype_property(receiver.text, key) {
			return true
		}
		object_prototype := runtime.current_constructor_prototype('Object',
			builtin_object_prototype_object())
		return stored_own_property_exists(object_prototype, key)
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
		if live_prototype := runtime.live_stored_prototype(receiver) {
			if has_property(live_prototype, key) {
				return true
			}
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
	if live_prototype := runtime.live_stored_prototype(receiver) {
		if has_property(live_prototype, key) {
			return true
		}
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

fn (mut runtime Runtime) array_like_has_property_number(receiver Value, index f64) !bool {
	if index >= 0 && index <= max_host_index_integer {
		key := int(index).str()
		if receiver.kind == .proxy {
			return runtime.proxy_has(receiver, key)
		}
		return runtime.array_like_has_property(receiver, key)
	}
	key := trim_number(index)
	if receiver.kind == .proxy {
		return runtime.proxy_has(receiver, key)
	}
	return runtime.array_like_has_property(receiver, key)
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
	if prototype := runtime.live_stored_prototype(receiver) {
		value := runtime.prototype_own_property_value(prototype, key, receiver)!
		if value.kind != .undefined || has_own_property(prototype, key) {
			return value
		}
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

fn array_like_sparse_previous_index(receiver Value, before int, length_number f64) ?int {
	mut previous := -1
	if receiver.kind == .array {
		for index in 0 .. min_int(receiver.items.len, int(length_number)) {
			if index < before && !array_index_is_hole(receiver, index)
				&& (previous == -1 || index > previous) {
				previous = index
			}
		}
	}
	previous = sparse_previous_index_from_keys(receiver.fields, before, length_number, previous)
	previous = sparse_previous_index_from_keys(receiver.hidden, before, length_number, previous)
	previous = sparse_previous_index_from_keys(receiver.proto_fields, before, length_number,
		previous)
	previous = sparse_previous_index_from_keys(receiver.proto_hidden, before, length_number,
		previous)
	if previous == -1 {
		return none
	}
	return previous
}

fn array_like_sparse_next_index_number(receiver Value, after f64, length_number f64) ?f64 {
	mut next := 0.0
	mut found := false
	if receiver.kind == .array {
		item_limit := sparse_host_item_limit(length_number)
		for index in 0 .. min_int(receiver.items.len, item_limit) {
			index_number := f64(index)
			if index_number > after && !array_index_is_hole(receiver, index)
				&& (!found || index_number < next) {
				next = index_number
				found = true
			}
		}
	}
	next, found = sparse_next_number_from_keys(receiver.fields, after, length_number, next,
		found)
	next, found = sparse_next_number_from_keys(receiver.hidden, after, length_number, next,
		found)
	next, found = sparse_next_number_from_keys(receiver.proto_fields, after, length_number,
		next, found)
	next, found = sparse_next_number_from_keys(receiver.proto_hidden, after, length_number,
		next, found)
	if !found {
		return none
	}
	return next
}

fn array_like_sparse_previous_index_number(receiver Value, before f64, length_number f64) ?f64 {
	mut previous := 0.0
	mut found := false
	if receiver.kind == .array {
		item_limit := sparse_host_item_limit(length_number)
		for index in 0 .. min_int(receiver.items.len, item_limit) {
			index_number := f64(index)
			if index_number < before && !array_index_is_hole(receiver, index)
				&& (!found || index_number > previous) {
				previous = index_number
				found = true
			}
		}
	}
	previous, found = sparse_previous_number_from_keys(receiver.fields, before, length_number,
		previous, found)
	previous, found = sparse_previous_number_from_keys(receiver.hidden, before, length_number,
		previous, found)
	previous, found = sparse_previous_number_from_keys(receiver.proto_fields, before,
		length_number, previous, found)
	previous, found = sparse_previous_number_from_keys(receiver.proto_hidden, before,
		length_number, previous, found)
	if !found {
		return none
	}
	return previous
}

fn collect_sparse_index_keys(values map[string]Value, length_number f64, mut seen map[int]bool) {
	for key in values.keys() {
		index_key := sparse_visible_index_key(key)
		if !decimal_index_key_in_range(index_key, 0.0, length_number) {
			continue
		}
		seen[int(index_key.i64())] = true
	}
}

fn sparse_next_index_from_keys(values map[string]Value, after int, length_number f64, current int) int {
	mut next := current
	for key in values.keys() {
		index_key := sparse_visible_index_key(key)
		if !decimal_index_key_in_range(index_key, f64(after + 1), length_number) {
			continue
		}
		index := int(index_key.i64())
		if next == -1 || index < next {
			next = index
		}
	}
	return next
}

fn sparse_previous_index_from_keys(values map[string]Value, before int, length_number f64, current int) int {
	mut previous := current
	for key in values.keys() {
		index_key := sparse_visible_index_key(key)
		if !decimal_index_key_in_range(index_key, 0.0, length_number) {
			continue
		}
		index := int(index_key.i64())
		if index < before && (previous == -1 || index > previous) {
			previous = index
		}
	}
	return previous
}

fn sparse_next_number_from_keys(values map[string]Value, after f64, length_number f64, current f64, current_found bool) (f64, bool) {
	mut next := current
	mut found := current_found
	for key in values.keys() {
		index_key := sparse_visible_index_key(key)
		if !decimal_index_key_in_range(index_key, after + 1.0, length_number) {
			continue
		}
		index := index_key.f64()
		if !found || index < next {
			next = index
			found = true
		}
	}
	return next, found
}

fn sparse_host_item_limit(length_number f64) int {
	if length_number > max_host_index_integer {
		return int(max_host_index_integer)
	}
	return int(length_number)
}

fn sparse_previous_number_from_keys(values map[string]Value, before f64, length_number f64, current f64, current_found bool) (f64, bool) {
	mut previous := current
	mut found := current_found
	for key in values.keys() {
		index_key := sparse_visible_index_key(key)
		if !decimal_index_key_in_range(index_key, 0.0, length_number) {
			continue
		}
		index := index_key.f64()
		if index < before && (!found || index > previous) {
			previous = index
			found = true
		}
	}
	return previous, found
}

fn sparse_visible_index_key(key string) string {
	if is_accessor_storage_key(key) {
		return accessor_visible_key(key)
	}
	return key
}
