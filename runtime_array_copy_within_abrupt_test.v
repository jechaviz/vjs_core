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
