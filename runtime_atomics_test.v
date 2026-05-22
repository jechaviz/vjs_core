module veloscript_core

fn test_runtime_shared_array_buffer_constructor_seed() {
	result := run('var b = new SharedArrayBuffer(4); b.byteLength + ":" + (b instanceof SharedArrayBuffer) + ":" + typeof SharedArrayBuffer;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '4:true:function'
}

fn test_runtime_atomics_load_store_and_arithmetic() {
	result := run('var a = new Int32Array([1, 2]); var old = Atomics.add(a, 0, 4); var stored = Atomics.store(a, 1, 9); old + ":" + a[0] + ":" + stored + ":" + Atomics.load(a, 1);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:5:9:9'
}

fn test_runtime_atomics_exchange_compare_exchange_and_lock_free() {
	result := run('var a = new Uint8Array([3]); var old = Atomics.exchange(a, 0, 7); var miss = Atomics.compareExchange(a, 0, 3, 9); var hit = Atomics.compareExchange(a, 0, 7, 11); old + ":" + miss + ":" + hit + ":" + a[0] + ":" + Atomics.isLockFree(4) + ":" + Object.keys(Atomics).length;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3:7:7:11:true:0'
}
