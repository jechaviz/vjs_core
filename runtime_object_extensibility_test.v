module veloscript_core

fn test_runtime_object_prevent_extensions_blocks_new_properties() {
	result := run('var o = {a: 1}; Object.preventExtensions(o); o.b = 2; Object.isExtensible(o) + ":" + o.a + ":" + o.b;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'false:1:undefined'
}

fn test_runtime_object_seal_marks_object_and_allows_existing_writes() {
	result := run('var o = {a: 1}; Object.seal(o); o.a = 2; o.b = 3; Object.isSealed(o) + ":" + Object.isFrozen(o) + ":" + o.a + ":" + o.b;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:false:2:undefined'
}

fn test_runtime_object_freeze_blocks_existing_writes() {
	result := run('var o = {a: 1}; var same = Object.freeze(o); o.a = 2; Object.isFrozen(o) + ":" + Object.isSealed(o) + ":" + Object.isExtensible(o) + ":" + o.a + ":" + (same === o);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:false:1:true'
}

fn test_runtime_object_seal_freeze_update_descriptor_flags() {
	result := run('var frozen = {a: 1}; Object.defineProperty(frozen, "hidden", {value: 2}); Object.freeze(frozen); var fd = Object.getOwnPropertyDescriptors(frozen); var sealed = {b: 3}; Object.seal(sealed); var sd = Object.getOwnPropertyDescriptor(sealed, "b"); fd.a.writable + ":" + fd.a.configurable + ":" + fd.hidden.writable + ":" + fd.hidden.configurable + ":" + sd.writable + ":" + sd.configurable;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'false:false:false:false:true:false'
}

fn test_runtime_object_set_prototype_of_preserves_extensibility_flags() {
	result := run('var proto = {p: 2}; var a = {x: 1}; Object.preventExtensions(a); Object.setPrototypeOf(a, proto); a.z = 3; var b = {y: 1}; Object.freeze(b); Object.setPrototypeOf(b, null); b.y = 9; Object.isExtensible(a) + ":" + a.p + ":" + a.z + ":" + Object.isFrozen(b) + ":" + Object.isSealed(b) + ":" + b.y + ":" + (Object.getPrototypeOf(b) === null);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'false:2:undefined:true:true:1:true'
}
