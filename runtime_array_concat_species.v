module veloscript_core

fn (mut runtime Runtime) array_species_error(receiver Value) !string {
	if receiver.kind != .array {
		return ''
	}
	constructor := runtime.object_get_property_value(receiver, 'constructor')!
	if runtime.throwing {
		return ''
	}
	if constructor.kind == .undefined {
		return ''
	}
	if constructor.kind !in [.object, .func, .native_func] {
		return 'Array constructor is not an object'
	}
	if value_realm(constructor) != default_realm_name && is_array_constructor_intrinsic(constructor) {
		return ''
	}
	species := runtime.object_get_property_value(constructor, property_key(symbol_species_value()))!
	if runtime.throwing {
		return ''
	}
	if species.kind == .undefined || species.kind == .null {
		return ''
	}
	if !runtime.reflect_is_constructor_value(species) {
		return 'Array species constructor is not a constructor'
	}
	return ''
}

fn (mut runtime Runtime) array_concat_species_constructed(receiver Value) !Value {
	if receiver.kind != .array {
		return undefined_value()
	}
	constructor := runtime.object_get_property_value(receiver, 'constructor')!
	if runtime.throwing || constructor.kind == .undefined {
		return undefined_value()
	}
	if constructor.kind !in [.object, .func, .native_func] {
		runtime.throw_type_error('Array constructor is not an object')
		return undefined_value()
	}
	if value_realm(constructor) != default_realm_name && is_array_constructor_intrinsic(constructor) {
		return undefined_value()
	}
	species := runtime.object_get_property_value(constructor, property_key(symbol_species_value()))!
	if runtime.throwing || species.kind == .undefined || species.kind == .null {
		return undefined_value()
	}
	if !runtime.reflect_is_constructor_value(species) {
		runtime.throw_type_error('Array species constructor is not a constructor')
		return undefined_value()
	}
	constructed := runtime.reflect_construct_target(species, [
		number_value(0),
	], species)!
	if runtime.throwing {
		return undefined_value()
	}
	return constructed
}
