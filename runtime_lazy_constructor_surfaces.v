module veloscript_core

fn lazy_constructor_static_property_value(base Value, key string) Value {
	if lazy_constructor_deleted(base, key) {
		return undefined_value()
	}
	if promise_constructor_is_lazy(base) {
		return promise_constructor_static_property_value(key)
	}
	if collection_constructor_is_lazy(base) {
		return collection_constructor_static_property_value(base, key)
	}
	if proxy_constructor_is_lazy(base) {
		return proxy_constructor_static_property_value(key)
	}
	if array_constructor_is_lazy(base) {
		return array_constructor_static_property_value(key)
	}
	if object_constructor_is_lazy(base) {
		return object_constructor_static_property_value(key)
	}
	if date_constructor_is_lazy(base) {
		return date_constructor_static_property_value(key)
	}
	if string_constructor_is_lazy(base) {
		return string_constructor_static_property_value(key)
	}
	if is_array_buffer_native(base.text) {
		return array_buffer_constructor_static_property_value(base, key)
	}
	if number_constructor_is_lazy(base) {
		return number_constructor_static_property_value(key)
	}
	if boolean_constructor_is_lazy(base) {
		return boolean_constructor_static_property_value(key)
	}
	if error_constructor_is_lazy(base) {
		return error_constructor_static_property_value(base, key)
	}
	if bigint_constructor_is_lazy(base) {
		return bigint_constructor_static_property_value(key)
	}
	if iterator_constructor_is_lazy(base) {
		return iterator_constructor_static_property_value(base, key)
	}
	if regexp_constructor_is_lazy(base) {
		return regexp_constructor_property_value(key)
	}
	if symbol_constructor_is_lazy(base) {
		return symbol_constructor_static_property_value(key)
	}
	return undefined_value()
}

fn lazy_constructor_static_has_property(base Value, key string) bool {
	if lazy_constructor_deleted(base, key) {
		return false
	}
	return (promise_constructor_is_lazy(base) && promise_constructor_static_has_property(key))
		|| (collection_constructor_is_lazy(base)
		&& collection_constructor_static_has_property(base, key))
		|| (proxy_constructor_is_lazy(base) && proxy_constructor_static_has_property(key))
		|| (array_constructor_is_lazy(base) && array_constructor_static_has_property(key))
		|| (object_constructor_is_lazy(base) && object_constructor_static_has_property(key))
		|| (date_constructor_is_lazy(base) && date_constructor_static_property_name(key))
		|| (string_constructor_is_lazy(base) && string_constructor_static_has_property(key))
		|| (is_array_buffer_native(base.text)
		&& array_buffer_constructor_static_has_property(base, key))
		|| (number_constructor_is_lazy(base) && number_constructor_static_has_property(key))
		|| (boolean_constructor_is_lazy(base) && boolean_constructor_static_has_property(key))
		|| (error_constructor_is_lazy(base) && error_constructor_static_has_property(base, key))
		|| (bigint_constructor_is_lazy(base) && bigint_constructor_static_has_property(key))
		|| (iterator_constructor_is_lazy(base) && iterator_constructor_static_has_property(key))
		|| (regexp_constructor_is_lazy(base) && regexp_constructor_has_property(key))
		|| (symbol_constructor_is_lazy(base) && symbol_constructor_static_has_property(key))
}

fn lazy_constructor_static_own_property(base Value, key string) OwnProperty {
	if regexp_constructor_is_lazy(base) && key in regexp_annex_b_accessor_names() {
		return OwnProperty{}
	}
	if boolean_constructor_is_lazy(base) && key == 'prototype' {
		return OwnProperty{
			exists:       true
			value:        boolean_constructor_static_property_value(key)
			writable:     false
			configurable: false
		}
	}
	if date_constructor_is_lazy(base) && key == 'prototype' {
		return OwnProperty{
			exists:       true
			value:        date_constructor_static_property_value(key)
			writable:     false
			configurable: false
		}
	}
	if number_constructor_is_lazy(base) && number_constructor_readonly_property_name(key) {
		return OwnProperty{
			exists:       true
			value:        number_constructor_static_property_value(key)
			writable:     false
			configurable: false
		}
	}
	value := lazy_constructor_static_property_value(base, key)
	if value.kind == .undefined {
		return OwnProperty{}
	}
	return OwnProperty{
		exists:       true
		value:        value
		writable:     true
		configurable: true
	}
}

fn append_lazy_constructor_static_property_names(base Value, mut keys []string) {
	mut index := property_key_index_for(keys)
	append_lazy_constructor_static_property_names_indexed(base, mut keys, mut index)
}

fn append_lazy_constructor_static_property_names_indexed(base Value, mut keys []string, mut index map[string]bool) {
	append_unique_property_keys(mut keys, lazy_constructor_static_property_names(base), mut index)
}

fn lazy_constructor_static_property_names(base Value) []string {
	if promise_constructor_is_lazy(base) {
		return promise_constructor_static_method_names()
	}
	if collection_constructor_is_lazy(base) {
		return collection_constructor_static_property_names(base)
	}
	if proxy_constructor_is_lazy(base) {
		return ['revocable']
	}
	if array_constructor_is_lazy(base) {
		return array_constructor_static_method_names()
	}
	if object_constructor_is_lazy(base) {
		return object_constructor_static_method_names()
	}
	if date_constructor_is_lazy(base) {
		return date_constructor_static_property_names()
	}
	if string_constructor_is_lazy(base) {
		return string_constructor_static_property_names()
	}
	if is_array_buffer_native(base.text) {
		return array_buffer_constructor_static_property_names(base)
	}
	if number_constructor_is_lazy(base) {
		return number_constructor_static_property_names()
	}
	if boolean_constructor_is_lazy(base) {
		return boolean_constructor_static_property_names()
	}
	if error_constructor_is_lazy(base) {
		return error_constructor_static_property_names(base)
	}
	if bigint_constructor_is_lazy(base) {
		return bigint_constructor_static_property_names()
	}
	if iterator_constructor_is_lazy(base) {
		return iterator_constructor_static_property_names()
	}
	if regexp_constructor_is_lazy(base) {
		mut names := ['escape']
		names << regexp_annex_b_accessor_names()
		return names
	}
	if symbol_constructor_is_lazy(base) {
		return symbol_constructor_static_property_names()
	}
	return []
}

fn lazy_constructor_deleted(base Value, key string) bool {
	if lazy_own_property_deleted(base, key) {
		return true
	}
	return is_accessor_storage_key(key)
		&& lazy_own_property_deleted(base, accessor_visible_key(key))
}
