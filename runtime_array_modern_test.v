module veloscript_core

fn test_runtime_array_at_supports_negative_indexes() {
	result := run('[10, 20, 30].at(-1) + ":" + [10].at(2);', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '30:undefined'
}

fn test_runtime_array_at_coerces_index_and_rejects_symbol() {
	result := run('var calls = 0; var index = { valueOf: function () { calls += 1; return 1; } }; var a = [0, 1, 2]; var caught = ""; try { a.at(Symbol()); } catch (e) { caught = e.name; } a.at(index) + ":" + calls + ":" + caught;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:1:TypeError'
}

fn test_runtime_array_flat_map_maps_and_flattens_one_level() {
	result := run('[1, 2, 3].flatMap(x => [x, x * 2]).join("-");', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-2-2-4-3-6'
}

fn test_runtime_array_from_mapper_and_this_arg() {
	result := run('var ctx = {base: 10}; var out = Array.from([1, 2, 3], function (value, index) { return this.base + value + index; }, ctx); out.join("-");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '11-13-15'
}

fn test_runtime_array_from_array_like_object_seed() {
	result := run('var base = {"0": "v", "1": "s", length: 2}; var mapped = Array.from({"0": 2, length: 1}, function (value, index) { return value * 3 + index; }); var sparse = Array.from({"1": "x", length: 3}); Array.from(base).join("") + ":" + mapped[0] + ":" + sparse.length + ":" + (sparse[0] === undefined) + ":" + sparse[1];',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'vs:6:3:true:x'
}

fn test_runtime_array_callback_helpers_bind_this_arg() {
	result := run('var ctx = {base: 10, min: 3, hit: 2}; var each = ""; var mapped = [1, 2].map(function (value, index, array) { return this.base + value + index + array.length; }, ctx).join("-"); var flat = [1, 2].flatMap(function (value) { return [this.base + value]; }, ctx).join("-"); var filtered = [1, 3, 4].filter(function (value) { return value >= this.min; }, ctx).join("-"); [1, 2].forEach(function (value, index) { each += this.base + value + index + "|"; }, ctx); var some = [1, 2, 3].some(function (value) { return value === this.hit; }, ctx); var every = [11, 12].every(function (value) { return value > this.base; }, ctx); var found = [1, 2, 3].find(function (value) { return value === this.hit; }, ctx); var foundIndex = [1, 2, 3].findIndex(function (value) { return value === this.hit; }, ctx); var foundLast = [1, 2, 3, 2].findLast(function (value) { return value === this.hit; }, ctx); var foundLastIndex = [1, 2, 3, 2].findLastIndex(function (value) { return value === this.hit; }, ctx); mapped + ":" + flat + ":" + filtered + ":" + each + ":" + some + ":" + every + ":" + found + ":" + foundIndex + ":" + foundLast + ":" + foundLastIndex;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '13-15:11-12:3-4:11|13|:true:true:2:1:2:3'
}

fn test_runtime_array_filter_binds_global_singleton_this_arg() {
	source := 'var accessed = false; function callbackfn(value) { accessed = true; return this === Math; } var out = [11].filter(callbackfn, Math); accessed + ":" + out[0];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:11'
}

fn test_runtime_array_callbacks_accept_native_functions_seed() {
	result := run('[1, 2.5, 3].filter(Number.isInteger).join("-") + ":" + [1, 2, 3].map(String).join("") + ":" + [1, 2].reduce(Number.isInteger) + ":" + [1, 2].reduceRight(Number.isInteger);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-3:123:true:true'
}

fn test_runtime_array_from_detached_mapper() {
	result := run('var from = Array.from; from("ab", function (value, index) { return value + index; }).join("-");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a0-b1'
}
