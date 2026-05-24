module veloscript_core

fn test_runtime_object_assign_values_and_entries() {
	result := run('var target = {a: 1}; var result = Object.assign(target, {b: 2}, {a: 3}); var entries = Object.entries(result).map(pair => pair[0] + pair[1]).join("-"); target.a + ":" + target.b + ":" + Object.values(result).join(",") + ":" + entries;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3:2:3,2:a3-b2'
}

fn test_runtime_array_from_and_of() {
	result := run('Array.from("ab").join("-") + ":" + Array.from([1, 2]).join("-") + ":" + Array.of(1, "x", true).join("|");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a-b:1-2:1|x|true'
}

fn test_runtime_string_modern_helpers() {
	result := run('"  VeloScript  ".trim().toLowerCase() + ":" + "veloscript".includes("script") + ":" + "veloscript".startsWith("velo") + ":" + "veloscript".endsWith("script") + ":" + "a,b,c".split(",").join("-");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'veloscript:true:true:true:a-b-c'
}

fn test_runtime_array_iteration_predicate_helpers() {
	result := run('var a = [1, 2, 3, 4]; a.some(x => x > 3) + ":" + a.every(x => x > 0) + ":" + a.find(x => x > 2) + ":" + a.findIndex(x => x === 3);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:3:2'
}

fn test_runtime_array_flat_flattens_one_level() {
	result := run('[1, [2, 3], 4].flat().join("-");', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-2-3-4'
}

fn test_runtime_array_concat_reverse_and_fill() {
	result := run('var a = [1, 2]; var b = a.concat([3, 4], 5); b.reverse(); var c = [0, 0, 0, 0]; c.fill(7, 1, 3); a.join("-") + ":" + b.join("-") + ":" + c.join("-");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-2:5-4-3-2-1:0-7-7-0'
}
