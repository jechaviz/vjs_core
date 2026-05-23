module veloscript_core

fn test_runtime_abstract_module_source_constructor_surface() {
	source := 'var C = $262.AbstractModuleSource; var pd = Object.getOwnPropertyDescriptor(C, "prototype"); var cd = Object.getOwnPropertyDescriptor(C.prototype, "constructor"); typeof C + ":" + C.name + ":" + C.length + ":" + pd.writable + ":" + pd.enumerable + ":" + pd.configurable + ":" + (cd.value === C) + ":" + cd.writable + ":" + cd.enumerable + ":" + cd.configurable + ":" + (Object.getPrototypeOf(C) === Function.prototype) + ":" + (Object.getPrototypeOf(C.prototype) === Object.prototype);'
	result := run(source, empty_dom(), RuntimePolicy{
		max_runtime_ms: 1000
	})
	assert result.ok, result.error
	assert result.value.display() == 'function:AbstractModuleSource:0:false:false:false:true:true:false:true:true:true'
}

fn test_runtime_abstract_module_source_to_string_tag_getter_and_constructor_throw() {
	source := 'var desc = Object.getOwnPropertyDescriptor($262.AbstractModuleSource.prototype, Symbol.toStringTag); var name = ""; try { new $262.AbstractModuleSource(); } catch (e) { name = e.name; } typeof desc.get + ":" + desc.set + ":" + desc.enumerable + ":" + desc.configurable + ":" + desc.get.call(262) + ":" + desc.get.call($262.AbstractModuleSource.prototype) + ":" + name;'
	result := run(source, empty_dom(), RuntimePolicy{
		max_runtime_ms: 1000
	})
	assert result.ok, result.error
	assert result.value.display() == 'function:undefined:false:true:undefined:undefined:TypeError'
}
