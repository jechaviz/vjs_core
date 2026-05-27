module veloscript_core

const array_species_getter_native = 'Array.Symbol.species.get'

fn array_species_getter() Value {
	return function_with_metadata(native_function_value(array_species_getter_native, 0),
		'get [Symbol.species]', 0)
}
