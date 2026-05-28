module veloscript_core

fn test_runtime_array_copy_within_proxy_delete_abrupt() {
	source := 'var caught = ""; var o = {"42": true, length: 43}; var p = new Proxy(o, { deleteProperty: function(t, prop) { if (prop === "42") throw new TypeError("boom"); } }); try { Array.prototype.copyWithin.call(p, 42, 0); } catch (e) { caught = e.name + ":" + e.message; } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'TypeError:boom'
}

fn test_runtime_array_copy_within_delete_non_configurable_abrupt() {
	source := 'var caught = ""; var o = {length: 43}; Object.defineProperty(o, "42", { configurable: false, writable: true }); try { Array.prototype.copyWithin.call(o, 42, 0); } catch (e) { caught = e.name; } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'TypeError'
}

fn test_runtime_array_copy_within_same_index_observes_getter() {
	source := 'var caught = ""; var o = {length: 1}; Object.defineProperty(o, "0", { get: function() { throw new TypeError("boom"); } }); try { Array.prototype.copyWithin.call(o, 0, 0); } catch (e) { caught = e.name + ":" + e.message; } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'TypeError:boom'
}

fn test_runtime_array_copy_within_proxy_has_abrupt() {
	source := 'var caught = ""; var p = new Proxy({"0": 42, length: 1}, { has: function() { throw new TypeError("boom"); } }); try { Array.prototype.copyWithin.call(p, 0, 0); } catch (e) { caught = e.name + ":" + e.message; } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'TypeError:boom'
}

fn test_runtime_array_copy_within_setter_abrupt() {
	source := 'var caught = ""; var o = {"0": true, length: 43}; Object.defineProperty(o, "42", { set: function() { throw new TypeError("boom"); } }); try { Array.prototype.copyWithin.call(o, 42, 0); } catch (e) { caught = e.name + ":" + e.message; } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'TypeError:boom'
}

fn test_runtime_array_copy_within_call_updates_array_like_this_binding() {
	source := 'var start = Number.MAX_SAFE_INTEGER - 3; var o = {0: 0, 1: 1, 2: 2, length: Number.MAX_SAFE_INTEGER}; o[start] = -3; o[start + 2] = -1; Array.prototype.copyWithin.call(o, 0, start, start + 3); o[0] + ":" + (1 in o) + ":" + o[2];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '-3:false:-1'
}

fn test_runtime_array_copy_within_reads_custom_array_prototype_after_start_coercion() {
	source := 'function longDenseArray() { var a = [0]; for (var i = 0; i < 32; i++) a[i] = i; return a; } var currArray = longDenseArray(); Object.setPrototypeOf(currArray, longDenseArray()); function shorten() { currArray.length = 5; return 24; } currArray.copyWithin(0, { valueOf: shorten }); currArray[0] + ":" + currArray[4] + ":" + currArray[7] + ":" + currArray.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.report()
	assert result.value.display() == '24:28:31:8'
}

fn test_runtime_array_copy_within_call_does_not_rebind_boolean_literals() {
	source := 'var result = Array.prototype.copyWithin.call(true); (result instanceof Boolean) + ":" + true;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true'
}
