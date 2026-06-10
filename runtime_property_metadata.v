module veloscript_core

const descriptor_writable_prefix = '__veloscript_descriptor_writable__:'
const descriptor_configurable_prefix = '__veloscript_descriptor_configurable__:'
const descriptor_enumerable_prefix = '__veloscript_descriptor_enumerable__:'
const lazy_deleted_prefix = '__veloscript_lazy_deleted__:'
const property_order_storage_key = '__veloscript_property_order__'
const typed_array_fixed_length_key = '__veloscript_typed_array_fixed_length__'

fn descriptor_writable_key(key string) string {
	return descriptor_writable_prefix + key
}

fn descriptor_configurable_key(key string) string {
	return descriptor_configurable_prefix + key
}

fn descriptor_enumerable_key(key string) string {
	return descriptor_enumerable_prefix + key
}

fn lazy_deleted_key(key string) string {
	return lazy_deleted_prefix + key
}

fn is_descriptor_storage_key(key string) bool {
	return key.starts_with(descriptor_writable_prefix)
		|| key.starts_with(descriptor_configurable_prefix)
		|| key.starts_with(descriptor_enumerable_prefix)
}

fn is_internal_storage_key(key string) bool {
	return is_descriptor_storage_key(key) || is_core_internal_storage_key(key)
		|| is_resource_internal_storage_key(key) || is_prefixed_internal_storage_key(key)
}

fn is_core_internal_storage_key(key string) bool {
	return key in [
		regexp_realm_key,
		regexp_subclass_key,
		error_data_key,
		error_stack_value_key,
		disposable_stack_disposed_key,
		disposable_stack_kind_key,
		iterator_detachment_sensitive_key,
		function_realm_key,
		function_source_storage_key,
		async_generator_slot_key,
		array_identity_key,
		object_identity_key,
		function_identity_key,
		binding_identity_key,
		collection_identity_key,
		array_buffer_identity_key,
		json_raw_brand_key,
		arrow_function_this_key,
		array_length_storage_key,
		object_prototype_storage_key,
		class_native_super_key,
		class_constructor_kind_key,
		property_order_storage_key,
		primitive_wrapper_value_storage_key,
		null_prototype_object_key,
		realm_global_binding_key,
		weak_ref_target_key,
		finalization_registry_callback_key,
		deferred_module_source_key,
	]
}

fn is_resource_internal_storage_key(key string) bool {
	return key in [
		typed_array_buffer_ref_key,
		typed_array_buffer_value_key,
		typed_array_byte_offset_key,
		typed_array_fixed_length_key,
		array_buffer_max_byte_length_key,
		array_buffer_resizable_key,
		array_buffer_detached_key,
		array_buffer_immutable_key,
	]
}

fn is_prefixed_internal_storage_key(key string) bool {
	return key.starts_with(typed_array_materialized_prefix)
		|| key.starts_with(typed_array_buffer_materialized_prefix) || key.starts_with('[[Temporal.')
		|| key.starts_with(lazy_deleted_prefix) || is_property_ref_key(key)
}

fn lazy_own_property_deleted(base Value, key string) bool {
	marker := base.hidden[lazy_deleted_key(key)] or { return false }
	return marker.truthy()
}

fn stored_own_property_exists(base Value, key string) bool {
	if key in base.fields {
		return true
	}
	if key in base.hidden {
		return true
	}
	if stored_accessor_property_exists(base, key) {
		return true
	}
	return false
}

fn stored_accessor_property_exists(base Value, key string) bool {
	return accessor_get_key(key) in base.hidden || accessor_set_key(key) in base.hidden
}

fn property_descriptor_writable(base Value, key string) bool {
	if is_runtime_global_object(base) && is_readonly_global_constant_property_name(key)
		&& !lazy_own_property_deleted(base, key) {
		return false
	}
	marker := base.hidden[descriptor_writable_key(key)] or { return true }
	return marker.truthy()
}

fn property_descriptor_configurable(base Value, key string, default_value bool) bool {
	if is_runtime_global_object(base) && is_readonly_global_constant_property_name(key)
		&& !lazy_own_property_deleted(base, key) {
		return false
	}
	marker := base.hidden[descriptor_configurable_key(key)] or { return default_value }
	return marker.truthy()
}

fn property_descriptor_enumerable(base Value, key string, default_value bool) bool {
	marker := base.hidden[descriptor_enumerable_key(key)] or { return default_value }
	return marker.truthy()
}

fn sync_descriptor_writable(mut hidden map[string]Value, descriptor Value, key string) {
	if !stored_own_property_exists(descriptor, 'writable') {
		return
	}
	if descriptor_value(descriptor, 'writable').truthy() {
		hidden.delete(descriptor_writable_key(key))
		return
	}
	hidden[descriptor_writable_key(key)] = bool_value(false)
}

fn sync_descriptor_configurable(mut hidden map[string]Value, descriptor Value, key string, existed bool) {
	if !stored_own_property_exists(descriptor, 'configurable') && existed {
		return
	}
	if descriptor_value(descriptor, 'configurable').truthy() {
		hidden.delete(descriptor_configurable_key(key))
		return
	}
	hidden[descriptor_configurable_key(key)] = bool_value(false)
}

fn sync_descriptor_enumerable(mut hidden map[string]Value, descriptor Value, key string) {
	if !stored_own_property_exists(descriptor, 'enumerable') {
		return
	}
	if descriptor_value(descriptor, 'enumerable').truthy() {
		hidden[descriptor_enumerable_key(key)] = bool_value(true)
		return
	}
	hidden[descriptor_enumerable_key(key)] = bool_value(false)
}

fn append_property_order(mut hidden map[string]Value, key string, existed bool) {
	if existed || is_internal_storage_key(key) {
		return
	}
	mut keys := property_order_keys(hidden)
	if key !in keys {
		keys << key
		hidden[property_order_storage_key] = property_order_value(keys)
	}
}

fn remove_property_order(mut hidden map[string]Value, key string) {
	if is_internal_storage_key(key) {
		return
	}
	keys := property_order_keys(hidden)
	kept := property_order_without_key(keys, key) or { return }
	if kept.len == 0 {
		hidden.delete(property_order_storage_key)
		return
	}
	hidden[property_order_storage_key] = property_order_value(kept)
}

fn property_order_without_key(keys []string, key string) ?[]string {
	mut kept := []string{cap: keys.len}
	mut removed := false
	for existing in keys {
		if existing == key {
			removed = true
			continue
		}
		kept << existing
	}
	if !removed {
		return none
	}
	return kept
}

fn property_order_keys(hidden map[string]Value) []string {
	marker := hidden[property_order_storage_key] or { return []string{} }
	if marker.kind == .str {
		return marker.text.split('|')
	}
	if marker.kind != .array {
		return []string{}
	}
	mut keys := []string{cap: marker.items.len}
	for item in marker.items {
		if item.kind == .str {
			keys << item.text
		}
	}
	return keys
}

fn property_order_value(keys []string) Value {
	return Value{
		kind:  .array
		text:  'PropertyOrder'
		items: string_values_owned(keys)
	}
}
