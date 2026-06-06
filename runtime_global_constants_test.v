module veloscript_core

fn test_runtime_global_infinity_descriptor_is_readonly() {
	source := 'var d = Object.getOwnPropertyDescriptor(this, "Infinity"); d.value + ":" + d.writable + ":" + d.enumerable + ":" + d.configurable;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'Infinity:false:false:false'
}

fn test_runtime_global_infinity_assignment_is_noop_in_sloppy_mode() {
	source := 'Infinity = true; typeof Infinity + ":" + String(Infinity);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'number:Infinity'
}

fn test_runtime_global_infinity_member_assignment_is_noop_in_sloppy_mode() {
	source := 'this.Infinity = true; typeof Infinity + ":" + String(this.Infinity);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'number:Infinity'
}

fn test_runtime_global_infinity_delete_is_false() {
	source := '(delete Infinity) + ":" + String(Infinity);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'false:Infinity'
}
