module veloscript_core

fn test_runtime_error_prototype_constructor_descriptor_is_canonical() {
	source := 'var d = Object.getOwnPropertyDescriptor(Error.prototype, "constructor"); [d.value === Error, d.writable, d.enumerable, d.configurable].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true:false:true'
}
