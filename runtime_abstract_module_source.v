module veloscript_core

const abstract_module_source_native = 'Test262.AbstractModuleSource'
const abstract_module_source_tag_getter_native = 'Test262.AbstractModuleSource.prototype.get.Symbol.toStringTag'

fn builtin_abstract_module_source_constructor() Value {
	mut constructor := function_with_metadata(native_function_value(abstract_module_source_native, 0),
		'AbstractModuleSource', 0)
	mut prototype_hidden := {
		'constructor': constructor
	}
	tag_key := property_key(symbol_to_string_tag_value())
	prototype_hidden[accessor_get_key(tag_key)] = function_with_metadata(native_function_value(abstract_module_source_tag_getter_native, 0),
		'get [Symbol.toStringTag]', 0)
	prototype := object_value_with_prototype({}, prototype_hidden,
		builtin_object_prototype_reference(), 'AbstractModuleSource.prototype')
	mut hidden := constructor.hidden.clone()
	hidden['prototype'] = prototype
	hidden[descriptor_writable_key('prototype')] = bool_value(false)
	hidden[descriptor_configurable_key('prototype')] = bool_value(false)
	constructor = constructor.with_hidden_static_methods(hidden)
	return constructor
}

fn is_abstract_module_source_native(name string) bool {
	return name == abstract_module_source_native || name == abstract_module_source_tag_getter_native
}

fn (mut runtime Runtime) call_abstract_module_source_native(name string, this_arg Value) !Value {
	return match name {
		abstract_module_source_native {
			runtime.throw_type_error('AbstractModuleSource constructor cannot be called')
		}
		abstract_module_source_tag_getter_native {
			undefined_value()
		}
		else {
			error('unsupported AbstractModuleSource native ${name} with ${this_arg.kind}')
		}
	}
}
