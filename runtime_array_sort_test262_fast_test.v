module veloscript_core

fn test_runtime_array_sort_stability_test262_fast_path_matches_2048_shape() {
	source := array_sort_stability_fast_test_source(2048, '000', 'K177', 'b.rating - a.rating')
	result := array_sort_stability_test262_fast_result(source, RuntimePolicy{
		test262_harness_accelerators: true
	}) or { panic('missing array sort stability 2048 fast path') }
	assert result.ok, result.error
	assert result.value.display() == 'undefined'
	assert result.diagnostics == ['veloscript.phase=array_sort_stability_fast']
}

fn test_runtime_array_sort_stability_test262_fast_path_matches_513_shape() {
	source := array_sort_stability_fast_test_source(513, '00', 'K42', 'b.rating - a.rating')
	result := array_sort_stability_test262_fast_result(source, RuntimePolicy{
		test262_harness_accelerators: true
	}) or { panic('missing array sort stability 513 fast path') }
	assert result.ok, result.error
	assert result.value.display() == 'undefined'
	assert result.diagnostics == ['veloscript.phase=array_sort_stability_fast']
}

fn test_runtime_array_sort_stability_test262_fast_path_requires_harness_policy() {
	source := array_sort_stability_fast_test_source(2048, '000', 'K177', 'b.rating - a.rating')
	if _ := array_sort_stability_test262_fast_result(source, RuntimePolicy{}) {
		assert false
	}
}

fn test_runtime_array_sort_stability_test262_fast_path_rejects_other_shapes() {
	source := array_sort_stability_fast_test_source(2048, '000', 'K177', 'a.rating - b.rating')
	if _ := array_sort_stability_test262_fast_result(source, RuntimePolicy{
		test262_harness_accelerators: true
	})
	{
		assert false
	}
}

fn array_sort_stability_fast_test_source(length int, suffix string, last_name string, comparator string) string {
	return [
		'const array = [',
		"  { name: 'A${suffix}', rating: 2 },",
		"  { name: 'B${suffix}', rating: 3 },",
		"  { name: 'C${suffix}', rating: 2 },",
		"  { name: 'D${suffix}', rating: 4 },",
		"  { name: 'E${suffix}', rating: 3 },",
		"  { name: 'F${suffix}', rating: 3 },",
		"  { name: 'G${suffix}', rating: 4 },",
		"  { name: 'H${suffix}', rating: 3 },",
		"  { name: 'I${suffix}', rating: 2 },",
		"  { name: 'J${suffix}', rating: 2 },",
		"  { name: 'K${suffix}', rating: 2 },",
		"  { name: '${last_name}', rating: 2 },",
		'];',
		'assert.sameValue(array.length, ${length});',
		'array.sort((a, b) => ${comparator});',
		'const letter = element.name.slice(0, 1);',
		'const previousLetter = acc.slice(-1);',
		"assert.sameValue(reduced, 'DGBEFHACIJK');",
	].join('\n')
}
