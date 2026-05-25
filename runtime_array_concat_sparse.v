module veloscript_core

fn (mut runtime Runtime) array_concat_append_sparse_array_like_items(mut acc ArrayConcatAccumulator, value Value, length f64) ! {
	keys := sparse_array_like_own_indexes(value, length)
	mut cursor := 0.0
	for index in keys {
		index_number := f64(index)
		if index_number > cursor {
			acc.append_holes(index_number - cursor)
		}
		key := index.str()
		if runtime.array_concat_has_property(value, key) {
			acc.append_value(runtime.object_get_property_value(value, key)!)
			if runtime.throwing {
				return
			}
		} else {
			acc.append_hole()
		}
		cursor = index_number + 1.0
	}
	if length > cursor {
		acc.append_holes(length - cursor)
	}
}

fn sparse_array_like_own_indexes(value Value, length f64) []int {
	mut seen := map[int]bool{}
	mut indexes := []int{}
	for key in value.fields.keys() {
		collect_sparse_array_like_index(mut indexes, mut seen, key, length)
	}
	for key in value.hidden.keys() {
		collect_sparse_array_like_index(mut indexes, mut seen, accessor_visible_key(key), length)
	}
	indexes.sort()
	return indexes
}

fn collect_sparse_array_like_index(mut indexes []int, mut seen map[int]bool, key string, length f64) {
	if key == '' || !key[0].is_digit() {
		return
	}
	index := key.int()
	if index < 0 || f64(index) >= length || seen[index] {
		return
	}
	if index.str() != key {
		return
	}
	seen[index] = true
	indexes << index
}
