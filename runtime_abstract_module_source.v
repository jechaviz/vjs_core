module veloscript_core

const abstract_module_source_native = 'Test262.AbstractModuleSource'
const abstract_module_source_tag_getter_native = 'Test262.AbstractModuleSource.prototype.get.Symbol.toStringTag'
const abstract_module_source_kind_key = '[[ModuleSourceKind]]'
const abstract_module_source_specifier_key = '[[ModuleSourceSpecifier]]'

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
			abstract_module_source_to_string_tag(this_arg)
		}
		else {
			error('unsupported AbstractModuleSource native ${name} with ${this_arg.kind}')
		}
	}
}

fn (mut runtime Runtime) module_source_object_value(specifier string) Value {
	return runtime.object_value_with_identity(object_value_with_prototype({}, {
		abstract_module_source_kind_key:      string_value('ModuleSource')
		abstract_module_source_specifier_key: string_value(specifier)
	}, abstract_module_source_prototype_reference(), 'ModuleSource'))
}

fn abstract_module_source_prototype_reference() Value {
	constructor := function_with_metadata(native_function_value(abstract_module_source_native, 0),
		'AbstractModuleSource', 0)
	mut hidden := {
		'constructor': constructor
	}
	tag_key := property_key(symbol_to_string_tag_value())
	hidden[accessor_get_key(tag_key)] = function_with_metadata(native_function_value(abstract_module_source_tag_getter_native, 0),
		'get [Symbol.toStringTag]', 0)
	return object_value_with_prototype({}, hidden, builtin_object_prototype_reference(),
		'AbstractModuleSource.prototype')
}

fn abstract_module_source_to_string_tag(this_arg Value) Value {
	if this_arg.kind != .object {
		return undefined_value()
	}
	if kind := this_arg.hidden[abstract_module_source_kind_key] {
		return kind
	}
	return undefined_value()
}

fn module_source_specifier(value Value) ?string {
	if value.kind != .object {
		return none
	}
	if value.hidden[abstract_module_source_kind_key].kind != .str {
		return none
	}
	specifier := value.hidden[abstract_module_source_specifier_key] or { return none }
	if specifier.kind != .str {
		return none
	}
	return specifier.text
}
