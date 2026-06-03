module veloscript_core

const property_key_index_threshold = 16

fn property_key_index_for(keys []string) map[string]bool {
	if keys.len < property_key_index_threshold {
		return map[string]bool{}
	}
	mut index := map[string]bool{}
	for key in keys {
		index[key] = true
	}
	return index
}

fn property_key_seen(keys []string, index map[string]bool, key string) bool {
	if index.len > 0 {
		return index[key]
	}
	return key in keys
}

fn append_unique_property_key(mut keys []string, key string, mut index map[string]bool) {
	if property_key_seen(keys, index, key) {
		return
	}
	keys << key
	if index.len > 0 {
		index[key] = true
		return
	}
	if keys.len == property_key_index_threshold {
		index = property_key_index_for(keys)
	}
}

fn append_unique_property_keys(mut keys []string, incoming []string, mut index map[string]bool) {
	for key in incoming {
		append_unique_property_key(mut keys, key, mut index)
	}
}
