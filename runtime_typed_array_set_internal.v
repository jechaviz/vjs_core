module veloscript_core

struct TypedArraySetOutcome {
	handled          bool
	ok               bool
	target           Value
	receiver         Value
	target_updated   bool
	receiver_updated bool
}

fn (mut runtime Runtime) typed_array_set_property(target Value, key string, value Value, receiver Value) !TypedArraySetOutcome {
	return runtime.typed_array_set_property_with_refs(target, key, value, receiver, '', '')
}

fn (mut runtime Runtime) typed_array_set_property_with_refs(target Value, key string, value Value, receiver Value, target_ref string, receiver_ref string) !TypedArraySetOutcome {
	if !is_typed_array_value(target) {
		return TypedArraySetOutcome{}
	}
	if numeric_index := typed_array_canonical_numeric_index_string(key) {
		if typed_array_set_same_receiver(target, receiver) {
			live_ref := if target_ref != '' { target_ref } else { receiver_ref }
			updated := runtime.typed_array_set_same_receiver_index(target, numeric_index, value,
				live_ref)!
			return TypedArraySetOutcome{
				handled:        true
				ok:             !runtime.throwing
				target:         updated
				target_updated: true
			}
		}
		if !runtime.typed_array_is_valid_integer_index(target, numeric_index) {
			return TypedArraySetOutcome{
				handled: true
				ok:      true
			}
		}
	}
	return runtime.typed_array_set_ordinary(target, key, value, receiver, receiver_ref)!
}

fn typed_array_set_same_receiver(target Value, receiver Value) bool {
	if same_value_identity(target, receiver) {
		return true
	}
	return strict_equal(target, receiver)
}

fn (mut runtime Runtime) typed_array_set_same_receiver_index(target Value, index TypedArrayNumericIndex, value Value, target_ref string) !Value {
	stored := runtime.typed_array_coerce_element(target.text, value)!
	if runtime.throwing {
		return target
	}
	live_target := if target_ref != '' { runtime.lookup(target_ref) or { target } } else { target }
	if !runtime.typed_array_is_valid_integer_index(live_target, index) {
		return live_target
	}
	return runtime.typed_array_store_current_index(live_target, int(index.value), stored)!
}

fn (mut runtime Runtime) typed_array_set_ordinary(target Value, key string, value Value, receiver Value, receiver_ref string) !TypedArraySetOutcome {
	property := own_property(target, key)
	if property.exists {
		if property.accessor {
			if !is_callable(property.set) {
				return TypedArraySetOutcome{
					handled: true
				}
			}
			runtime.call_callable_value(property.set, [value], receiver)!
			return TypedArraySetOutcome{
				handled: true
				ok:      !runtime.throwing
			}
		}
		if !property.writable {
			return TypedArraySetOutcome{
				handled: true
			}
		}
	} else if runtime.object_set_property_value_with_receiver(target, key, value, receiver)! {
		return TypedArraySetOutcome{
			handled: true
			ok:      !runtime.throwing
		}
	}
	return runtime.typed_array_set_receiver_data_property(receiver, key, value, receiver_ref)!
}

fn (mut runtime Runtime) typed_array_set_receiver_data_property(receiver Value, key string, value Value, receiver_ref string) !TypedArraySetOutcome {
	if !is_object_like_prototype(receiver) {
		return TypedArraySetOutcome{
			handled: true
		}
	}
	if receiver.kind == .proxy {
		ok := runtime.proxy_define_property(receiver, key, array_mutation_data_descriptor(value))!
		updated := if ok && !runtime.throwing {
			runtime.array_mutation_proxy_with_data_property(receiver, key, value)
		} else {
			receiver
		}
		return TypedArraySetOutcome{
			handled:          true
			ok:               ok && !runtime.throwing
			receiver:         updated
			receiver_updated: ok && !runtime.throwing
		}
	}
	if is_typed_array_value(receiver) {
		if numeric_index := typed_array_canonical_numeric_index_string(key) {
			if !runtime.typed_array_is_valid_integer_index(receiver, numeric_index) {
				return TypedArraySetOutcome{
					handled: true
				}
			}
			live_receiver := if receiver_ref != '' {
				runtime.lookup(receiver_ref) or { receiver }
			} else {
				receiver
			}
			updated := runtime.typed_array_set_same_receiver_index(live_receiver, numeric_index,
				value, receiver_ref)!
			return TypedArraySetOutcome{
				handled:          true
				ok:               !runtime.throwing
				receiver:         updated
				receiver_updated: true
			}
		}
	}
	receiver_property := own_property(receiver, key)
	if receiver_property.exists && (receiver_property.accessor || !receiver_property.writable) {
		return TypedArraySetOutcome{
			handled: true
		}
	}
	if !array_mutation_allows_data_write(receiver, key) {
		return TypedArraySetOutcome{
			handled: true
		}
	}
	mut updated := array_mutation_data_property(receiver, key, value)
	if is_typed_array_value(receiver) {
		mut hidden := updated.hidden.clone()
		append_property_order(mut hidden, key, receiver_property.exists)
		updated = value_with_own_properties(updated, updated.fields, hidden)
	}
	return TypedArraySetOutcome{
		handled:          true
		ok:               true
		receiver:         updated
		receiver_updated: true
	}
}

fn (mut runtime Runtime) typed_array_set_via_prototype(base Value, key string, value Value, receiver Value) !TypedArraySetOutcome {
	return runtime.typed_array_set_via_prototype_with_refs(base, key, value, receiver, '')
}

fn (mut runtime Runtime) typed_array_set_via_prototype_with_refs(base Value, key string, value Value, receiver Value, receiver_ref string) !TypedArraySetOutcome {
	prototype := runtime.live_stored_prototype(base) or { return TypedArraySetOutcome{} }
	if !is_typed_array_value(prototype) {
		return TypedArraySetOutcome{}
	}
	return runtime.typed_array_set_property_with_refs(prototype, key, value, receiver, '',
		receiver_ref)
}
