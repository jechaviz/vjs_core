module veloscript_core

fn virtual_getter_only_accessor_property(base Value, key string) bool {
	return array_buffer_constructor_species_key(base, key)
		|| regexp_constructor_species_key(base, key)
		|| collection_constructor_species_key(base, key)
}

fn virtual_species_accessor_receiver_value(base Value, key string, receiver Value) ?Value {
	if typed_array_constructor_species_key(base, key)
		|| array_buffer_constructor_species_key(base, key)
		|| regexp_constructor_species_key(base, key)
		|| collection_constructor_species_key(base, key) {
		return receiver
	}
	return none
}
