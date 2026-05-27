module veloscript_core

fn (mut runtime Runtime) array_concat_species_constructed(receiver Value) !Value {
	if !runtime.array_concat_default_is_array(receiver)! {
		if runtime.throwing {
			return undefined_value()
		}
		return undefined_value()
	}
	source := runtime.array_species_source(receiver)
	mut constructor := if receiver.kind == .proxy {
		runtime.proxy_get(receiver, 'constructor')!
	} else {
		runtime.object_get_property_value(source, 'constructor')!
	}
	if runtime.throwing || constructor.kind == .undefined {
		return undefined_value()
	}
	constructor = runtime.array_species_live_constructor(constructor)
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
