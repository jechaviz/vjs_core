module veloscript_core

import math

struct ArrayReduceSeed {
	value Value
	index int
}

struct ArrayFlatMapSparseOutcome {
	handled bool
	items   []Value
}

struct ArraySparseIndexOfMatch {
	found bool
	index f64
}

const array_flat_map_sparse_min_length = 1024
const array_flat_map_sparse_density_divisor = 4

fn (mut runtime Runtime) array_at_values(receiver Value, values []Value) !Value {
	if receiver.is_nullish() {
		return runtime.throw_type_error('Array.prototype.at receiver is not object coercible')
	}
	length := runtime.array_like_length_value(receiver)!
	index_number := if values.len > 0 { runtime.to_number_value(values[0])! } else { 0.0 }
	if runtime.throwing {
		return undefined_value()
	}
	real_index := relative_index(to_integer_or_zero(index_number), length)
	if real_index < 0 || real_index >= length {
		return undefined_value()
	}
	return runtime.array_like_index_value(receiver, real_index)
}

fn to_integer_or_zero(number f64) int {
	if is_nan_number(number) || number == 0 {
		return 0
	}
	if !is_finite_number(number) {
		return if number < 0 { -2147483648 } else { 2147483647 }
	}
	return int(math.trunc(number))
}

fn (mut runtime Runtime) array_index_of_values(receiver Value, values []Value) !Value {
	if receiver.is_nullish() {
		return runtime.throw_type_error('Array.prototype.indexOf receiver is not object coercible')
	}
	receiver_ref := runtime.array_callback_receiver_ref(receiver)
	length_number := runtime.array_like_length_number_value(receiver)!
	mut current_receiver := runtime.array_callback_live_receiver(receiver, receiver_ref)
	if length_number <= 0 {
		return number_value(-1)
	}
	needle := if values.len > 0 { values[0] } else { undefined_value() }
	from_number := if values.len > 1 { runtime.to_number_value(values[1])! } else { 0.0 }
	if runtime.throwing {
		return undefined_value()
	}
	start_number := array_includes_start_number(from_number, length_number)
	if length_number > f64(runtime.policy.max_array_items) {
		return runtime.array_like_sparse_index_of(current_receiver, needle, start_number,
			length_number)
	}
	length := int(length_number)
	start := int(start_number)
	for index in start .. length {
		current_receiver = runtime.array_callback_live_receiver(receiver, receiver_ref)
		key := index.str()
		exists := if current_receiver.kind == .proxy {
			runtime.proxy_has(current_receiver, key)!
		} else {
			runtime.array_like_has_property(current_receiver, key)
		}
		if !exists {
			continue
		}
		item := runtime.array_like_index_value(current_receiver, index)!
		if runtime.throwing {
			return undefined_value()
		}
		if array_search_strict_equal(item, needle) {
			return number_value(index)
		}
	}
	return number_value(-1)
}

fn (mut runtime Runtime) array_last_index_of_values(receiver Value, values []Value) !Value {
	if receiver.is_nullish() {
		return runtime.throw_type_error('Array.prototype.lastIndexOf receiver is not object coercible')
	}
	receiver_ref := runtime.array_callback_receiver_ref(receiver)
	length_number := runtime.array_like_length_number_value(receiver)!
	mut current_receiver := runtime.array_callback_live_receiver(receiver, receiver_ref)
	if length_number <= 0 {
		return number_value(-1)
	}
	needle := if values.len > 0 { values[0] } else { undefined_value() }
	from_number := if values.len > 1 { runtime.to_number_value(values[1])! } else { length_number - 1 }
	if runtime.throwing {
		return undefined_value()
	}
	start_number := array_backward_start_number(from_number, length_number)
	if start_number < 0 {
		return number_value(-1)
	}
	if length_number > f64(runtime.policy.max_array_items) {
		return runtime.array_like_sparse_last_index_of(current_receiver, needle, start_number,
			length_number)
	}
	mut index := int(start_number)
	for index >= 0 {
		current_receiver = runtime.array_callback_live_receiver(receiver, receiver_ref)
		key := index.str()
		exists := if current_receiver.kind == .proxy {
			runtime.proxy_has(current_receiver, key)!
		} else {
			runtime.array_like_has_property(current_receiver, key)
		}
		if exists {
			item := runtime.array_like_index_value(current_receiver, index)!
			if runtime.throwing {
				return undefined_value()
			}
			if array_search_strict_equal(item, needle) {
				return number_value(index)
			}
		}
		if index == 0 {
			break
		}
		index--
	}
	return number_value(-1)
}

fn (mut runtime Runtime) array_like_sparse_last_index_of(receiver Value, needle Value, start f64, length f64) !Value {
	mut outcome := ArraySparseIndexOfMatch{
		index: -1
	}
	outcome = runtime.array_like_sparse_last_index_of_candidates(receiver.fields, receiver, needle,
		start, length, outcome)!
	outcome = runtime.array_like_sparse_last_index_of_candidates(receiver.hidden, receiver, needle,
		start, length, outcome)!
	outcome = runtime.array_like_sparse_last_index_of_candidates(receiver.proto_fields, receiver,
		needle, start, length, outcome)!
	outcome = runtime.array_like_sparse_last_index_of_candidates(receiver.proto_hidden, receiver,
		needle, start, length, outcome)!
	if outcome.found {
		return number_value(outcome.index)
	}
	return number_value(-1)
}

fn (mut runtime Runtime) array_like_sparse_index_of(receiver Value, needle Value, start f64, length f64) !Value {
	mut outcome := ArraySparseIndexOfMatch{
		index: length
	}
	outcome = runtime.array_like_sparse_index_of_candidates(receiver.fields, receiver, needle,
		start, length, outcome)!
	outcome = runtime.array_like_sparse_index_of_candidates(receiver.hidden, receiver, needle,
		start, length, outcome)!
	outcome = runtime.array_like_sparse_index_of_candidates(receiver.proto_fields, receiver,
		needle, start, length, outcome)!
	outcome = runtime.array_like_sparse_index_of_candidates(receiver.proto_hidden, receiver,
		needle, start, length, outcome)!
	if outcome.found {
		return number_value(outcome.index)
	}
	return number_value(-1)
}

fn (mut runtime Runtime) array_like_sparse_index_of_candidates(values map[string]Value, receiver Value, needle Value, start f64, length f64, current ArraySparseIndexOfMatch) !ArraySparseIndexOfMatch {
	mut best := current.index
	mut found := current.found
	for raw_key in values.keys() {
		key := accessor_visible_key(raw_key)
		if !decimal_index_key_in_range(key, start, length) {
			continue
		}
		index := key.f64()
		if found && index >= best {
			continue
		}
		item := runtime.array_like_index_number_value(receiver, index)!
		if runtime.throwing {
			return ArraySparseIndexOfMatch{
				found: found
				index: best
			}
		}
		if array_search_strict_equal(item, needle) {
			best = index
			found = true
		}
	}
	return ArraySparseIndexOfMatch{
		found: found
		index: best
	}
}

fn (mut runtime Runtime) array_like_sparse_last_index_of_candidates(values map[string]Value, receiver Value, needle Value, start f64, length f64, current ArraySparseIndexOfMatch) !ArraySparseIndexOfMatch {
	mut best := current.index
	mut found := current.found
	for raw_key in values.keys() {
		key := accessor_visible_key(raw_key)
		if !decimal_index_key_in_range(key, 0.0, length) {
			continue
		}
		index := key.f64()
		if index > start || (found && index <= best) {
			continue
		}
		item := runtime.array_like_index_number_value(receiver, index)!
		if runtime.throwing {
			return ArraySparseIndexOfMatch{
				found: found
				index: best
			}
		}
		if array_search_strict_equal(item, needle) {
			best = index
			found = true
		}
	}
	return ArraySparseIndexOfMatch{
		found: found
		index: best
	}
}

fn (mut runtime Runtime) array_keys_values(receiver Value) !Value {
	if receiver.is_nullish() {
		return runtime.throw_type_error('Array.prototype.keys receiver is not object coercible')
	}
	if is_typed_array_value(receiver) {
		return runtime.iterator_object_from_source_with_kind(receiver, 'key', true)
	}
	items := runtime.array_like_items_value(receiver)!
	return runtime.iterator_object_from_items_with_ref_and_kind(items, '', 'key')
}

fn (mut runtime Runtime) array_values_values(receiver Value) !Value {
	if receiver.is_nullish() {
		return runtime.throw_type_error('Array.prototype.values receiver is not object coercible')
	}
	if is_typed_array_value(receiver) {
		return runtime.iterator_object_from_source_with_kind(receiver, '', true)
	}
	items := runtime.array_like_items_value(receiver)!
	return runtime.iterator_object_from_items_with_ref_and_kind(items, '', '')
}

fn (mut runtime Runtime) array_entries_values(receiver Value) !Value {
	if receiver.is_nullish() {
		return runtime.throw_type_error('Array.prototype.entries receiver is not object coercible')
	}
	if is_typed_array_value(receiver) {
		return runtime.iterator_object_from_source_with_kind(receiver, 'entry', true)
	}
	items := runtime.array_like_items_value(receiver)!
	return runtime.iterator_object_from_items_with_ref_and_kind(items, '', 'entry')
}

fn (mut runtime Runtime) array_slice_values(receiver Value, values []Value) !Value {
	if receiver.is_nullish() {
		return error('Array.prototype.slice receiver is not object coercible')
	}
	length := runtime.array_like_length_value(receiver)!
	start_number := if values.len > 0 { runtime.to_number_value(values[0])! } else { 0.0 }
	end_number := if values.len > 1 && values[1].kind != .undefined {
		runtime.to_number_value(values[1])!
	} else {
		f64(length)
	}
	if runtime.throwing {
		return undefined_value()
	}
	from := clamp_index(int(math.trunc(start_number)), length)
	to := clamp_index(int(math.trunc(end_number)), length)
	if to <= from {
		return array_value([])
	}
	mut items := []Value{cap: to - from}
	for index in from .. to {
		items << runtime.array_like_index_value(receiver, index)!
	}
	return array_value(items)
}

fn (mut runtime Runtime) array_flat_values(receiver Value, values []Value) !Value {
	if receiver.is_nullish() {
		return runtime.throw_type_error('Array.prototype.flat receiver is not object coercible')
	}
	depth_number := if values.len == 0 || values[0].kind == .undefined {
		1.0
	} else {
		runtime.to_number_value(values[0])!
	}
	if runtime.throwing {
		return undefined_value()
	}
	depth := array_flat_depth_from_number(depth_number)
	length := runtime.array_like_length_value(receiver)!
	runtime.array_filter_species_preflight(receiver)!
	if runtime.throwing {
		return undefined_value()
	}
	mut out := []Value{}
	runtime.flatten_array_like_items_with_length(receiver, depth, length, mut out)!
	return runtime.array_filter_result(receiver, out)
}

fn array_flat_depth_from_number(depth_number f64) int {
	if depth_number == math.inf(1) {
		return 1_000_000_000
	}
	if depth_number <= 0 || depth_number != depth_number {
		return 0
	}
	return int(math.trunc(depth_number))
}

fn (mut runtime Runtime) array_flat_map_values(receiver Value, values []Value) !Value {
	if receiver.is_nullish() {
		return runtime.throw_type_error('Array.prototype.flatMap receiver is not object coercible')
	}
	receiver_ref := runtime.array_callback_receiver_ref(receiver)
	length := runtime.array_like_length_value(receiver)!
	if runtime.throwing {
		return undefined_value()
	}
	callback, this_arg := runtime.array_callback_context_values(values)!
	if runtime.throwing {
		return undefined_value()
	}
	result := runtime.array_species_construct_result(receiver, 0)!
	if runtime.throwing {
		return undefined_value()
	}
	mut out := []Value{}
	sparse := runtime.array_flat_map_sparse_values(receiver, receiver_ref, length, callback,
		this_arg)!
	if sparse.handled {
		return runtime.array_species_fill_result(result, sparse.items)
	}
	runtime.array_flat_map_dense_range_values(receiver, receiver_ref, 0, length, callback,
		this_arg, mut out)!
	return runtime.array_species_fill_result(result, out)
}

fn (mut runtime Runtime) array_flat_map_dense_range_values(receiver Value, receiver_ref string, start int, length int, callback Value, this_arg Value, mut out []Value) ! {
	for index in start .. length {
		current_receiver := runtime.array_callback_live_receiver(receiver, receiver_ref)
		key := index.str()
		exists := if current_receiver.kind == .proxy {
			runtime.proxy_has(current_receiver, key)!
		} else {
			runtime.array_like_has_property(current_receiver, key)
		}
		if !exists {
			continue
		}
		runtime.array_flat_map_index_value(current_receiver, index, callback, this_arg, mut out)!
	}
}

fn (mut runtime Runtime) array_flat_map_index_value(current_receiver Value, index int, callback Value, this_arg Value, mut out []Value) ! {
	item := runtime.array_like_index_value(current_receiver, index)!
	mapped := runtime.call_array_callback(callback, this_arg, item, index, current_receiver)!
	if runtime.array_flat_should_flatten(mapped) {
		runtime.flatten_array_like_items(mapped, 0, mut out)!
	} else {
		out << mapped
	}
}

fn (mut runtime Runtime) array_flat_map_sparse_values(receiver Value, receiver_ref string, length int, callback Value, this_arg Value) !ArrayFlatMapSparseOutcome {
	if length < array_flat_map_sparse_min_length || receiver.kind == .proxy {
		return ArrayFlatMapSparseOutcome{}
	}
	first_receiver := runtime.array_callback_live_receiver(receiver, receiver_ref)
	if first_receiver.kind == .proxy {
		return ArrayFlatMapSparseOutcome{}
	}
	mut indices := array_like_sparse_indices(first_receiver, f64(length))
	if indices.len * array_flat_map_sparse_density_divisor > length {
		return ArrayFlatMapSparseOutcome{}
	}
	mut queued := map[int]bool{}
	for index in indices {
		queued[index] = true
	}
	mut seen := map[int]bool{}
	mut out := []Value{}
	mut cursor := 0
	for cursor < indices.len {
		index := indices[cursor]
		cursor++
		if index < 0 || index >= length || seen[index] {
			continue
		}
		seen[index] = true
		current_receiver := runtime.array_callback_live_receiver(receiver, receiver_ref)
		if !runtime.array_like_has_property(current_receiver, index.str()) {
			continue
		}
		runtime.array_flat_map_index_value(current_receiver, index, callback, this_arg, mut out)!
		updated_receiver := runtime.array_callback_live_receiver(receiver, receiver_ref)
		if updated_receiver.kind == .proxy {
			runtime.array_flat_map_dense_range_values(receiver, receiver_ref, index + 1, length,
				callback, this_arg, mut out)!
			return ArrayFlatMapSparseOutcome{
				handled: true
				items:   out
			}
		}
		refreshed := array_like_sparse_indices(updated_receiver, f64(length))
		mut added := false
		for candidate in refreshed {
			if candidate > index && candidate < length && !seen[candidate] && !queued[candidate] {
				indices << candidate
				queued[candidate] = true
				added = true
			}
		}
		if added {
			indices.sort()
		}
	}
	return ArrayFlatMapSparseOutcome{
		handled: true
		items:   out
	}
}

fn (mut runtime Runtime) array_to_string_values(receiver Value) !Value {
	if receiver.is_nullish() {
		return error('Array.prototype.toString receiver is not object coercible')
	}
	return runtime.array_join_values(receiver, [undefined_value()])
}

fn (mut runtime Runtime) array_to_locale_string_values(receiver Value) !Value {
	if receiver.is_nullish() {
		return error('Array.prototype.toLocaleString receiver is not object coercible')
	}
	return string_value(runtime.array_to_locale_string(runtime.array_like_items_value(receiver)!)!)
}

fn (mut runtime Runtime) array_to_reversed_values(receiver Value) !Value {
	if receiver.is_nullish() {
		return error('Array.prototype.toReversed receiver is not object coercible')
	}
	mut items := runtime.array_like_items_value(receiver)!
	reverse_values_in_place(mut items)
	return array_value(items)
}

fn (mut runtime Runtime) array_to_sorted_values(receiver Value, values []Value) !Value {
	if receiver.is_nullish() {
		return error('Array.prototype.toSorted receiver is not object coercible')
	}
	comparator := if values.len > 0 { values[0] } else { undefined_value() }
	if comparator.kind != .undefined && comparator.kind != .func {
		return error('array toSorted comparator must be a function')
	}
	mut items := runtime.array_like_items_value(receiver)!
	runtime.sort_array_items(mut items, comparator)!
	return array_value(items)
}

fn (mut runtime Runtime) array_reduce_values(receiver Value, values []Value) !Value {
	if receiver.is_nullish() {
		return error('Array.prototype.reduce receiver is not object coercible')
	}
	if values.len == 0 || !is_callable(values[0]) {
		return runtime.throw_type_error('array reduce callback must be a function')
	}
	length := runtime.array_like_length_value(receiver)!
	mut index := 0
	mut acc := if values.len > 1 {
		values[1]
	} else {
		seed := runtime.array_first_reduce_seed(receiver, length)!
		index = seed.index
		seed.value
	}
	for index < length {
		if has_property(receiver, index.str()) {
			item := runtime.array_like_index_value(receiver, index)!
			acc = runtime.call_array_reduce_callback(values[0], acc, item, index, receiver)!
		}
		index++
	}
	return acc
}

fn (mut runtime Runtime) array_reduce_right_values(receiver Value, values []Value) !Value {
	if receiver.is_nullish() {
		return error('Array.prototype.reduceRight receiver is not object coercible')
	}
	if values.len == 0 || !is_callable(values[0]) {
		return runtime.throw_type_error('array reduceRight callback must be a function')
	}
	length := runtime.array_like_length_value(receiver)!
	mut index := length - 1
	mut acc := if values.len > 1 {
		values[1]
	} else {
		seed := runtime.array_last_reduce_seed(receiver, length)!
		index = seed.index
		seed.value
	}
	for index >= 0 {
		if has_property(receiver, index.str()) {
			item := runtime.array_like_index_value(receiver, index)!
			acc = runtime.call_array_reduce_callback(values[0], acc, item, index, receiver)!
		}
		if index == 0 {
			break
		}
		index--
	}
	return acc
}

fn (mut runtime Runtime) array_first_reduce_seed(receiver Value, length int) !ArrayReduceSeed {
	mut index := 0
	for index < length {
		if has_property(receiver, index.str()) {
			seed := runtime.array_like_index_value(receiver, index)!
			return ArrayReduceSeed{
				value: seed
				index: index + 1
			}
		}
		index++
	}
	return error('reduce of empty array with no initial value')
}

fn (mut runtime Runtime) array_last_reduce_seed(receiver Value, length int) !ArrayReduceSeed {
	mut index := length - 1
	for index >= 0 {
		if has_property(receiver, index.str()) {
			seed := runtime.array_like_index_value(receiver, index)!
			return ArrayReduceSeed{
				value: seed
				index: index - 1
			}
		}
		if index == 0 {
			break
		}
		index--
	}
	return error('reduceRight of empty array with no initial value')
}

fn (mut runtime Runtime) array_with_values(receiver Value, values []Value) !Value {
	if receiver.is_nullish() {
		return error('Array.prototype.with receiver is not object coercible')
	}
	if values.len < 2 {
		return error('array with requires index and value')
	}
	mut items := runtime.array_like_items_value(receiver)!
	index_number := runtime.to_number_value(values[0])!
	if runtime.throwing {
		return undefined_value()
	}
	index := relative_index(int(math.trunc(index_number)), items.len)
	if index < 0 || index >= items.len {
		return error('array with index out of range')
	}
	items[index] = values[1]
	return array_value(items)
}

fn (mut runtime Runtime) array_to_spliced_values(receiver Value, values []Value) !Value {
	if receiver.is_nullish() {
		return error('Array.prototype.toSpliced receiver is not object coercible')
	}
	base_items := runtime.array_like_items_value(receiver)!
	mut start := 0
	if values.len > 0 {
		start = int(math.trunc(runtime.to_number_value(values[0])!))
	}
	actual_start := clamp_index(start, base_items.len)
	mut delete_count := base_items.len - actual_start
	if values.len > 1 {
		delete_count = clamp_delete_count(int(math.trunc(runtime.to_number_value(values[1])!)),
			base_items.len - actual_start)
	}
	mut items := []Value{cap: base_items.len - delete_count + max_int(values.len - 2, 0)}
	items << base_items[..actual_start]
	if values.len > 2 {
		items << values[2..]
	}
	tail := actual_start + delete_count
	if tail < base_items.len {
		items << base_items[tail..]
	}
	return array_value(items)
}

fn reverse_values_in_place(mut items []Value) {
	for left := 0; left < items.len / 2; left++ {
		right := items.len - 1 - left
		tmp := items[left]
		items[left] = items[right]
		items[right] = tmp
	}
}
