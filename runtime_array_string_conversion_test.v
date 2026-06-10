module veloscript_core

fn test_runtime_array_to_string_uses_object_to_string_for_proxy_and_arguments() {
	source := 'var target = []; var pair = Proxy.revocable(target, {get: function(t, k, r) { return Reflect.get(t, k, r); }}); target.join = undefined; Array.prototype.toString.call(pair.proxy) + ":" + Array.prototype.toString.call((function(){ return arguments; })());'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '[object Array]:[object Arguments]'
}

fn test_runtime_array_to_locale_string_invokes_primitive_locale_method() {
	source := 'Boolean.prototype.toString = function() { return typeof this; }; [true, false].toLocaleString();'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'boolean,boolean'
}

fn test_runtime_collection_to_string_tag_is_live() {
	source := 'var before = Object.prototype.toString.call(new Set); delete Set.prototype[Symbol.toStringTag]; before + ":" + Object.prototype.toString.call(new Set);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '[object Set]:[object Object]'
}
