module veloscript_core

fn test_runtime_object_prototype_value_of_returns_receiver() {
	result := run('var proto = {p: 3}; var o = Object.create(proto); o.a = 2; var v = o.valueOf(); v.a + ":" + v.p + ":" + (v === o);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '2:3:true'
}

fn test_runtime_object_prototype_property_is_enumerable_checks_own_enumerable_properties() {
	result := run('var s = Symbol("s"); var proto = {p: 1}; var o = Object.create(proto); o.a = 1; o[s] = 4; Object.defineProperty(o, "h", {value: 2}); o.propertyIsEnumerable("a") + ":" + o.propertyIsEnumerable("h") + ":" + o.propertyIsEnumerable("p") + ":" + o.propertyIsEnumerable(s) + ":" + o.propertyIsEnumerable("missing");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:false:false:true:false'
}

fn test_runtime_object_prototype_is_prototype_of_uses_existing_prototype_chain() {
	result := run('var grand = {g: 1}; var proto = Object.create(grand); proto.p = 2; var child = Object.create(proto); var empty = {}; var made = Object.create(empty); proto.isPrototypeOf(child) + ":" + grand.isPrototypeOf(child) + ":" + child.isPrototypeOf(proto) + ":" + proto.isPrototypeOf({p: 2}) + ":" + empty.isPrototypeOf(made);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:false:false:true'
}

fn test_runtime_symbol_to_string_tag_customizes_object_to_string() {
	result := run('var tag = Symbol.toStringTag; var o = {}; o[tag] = "Velo"; o.toString() + ":" + tag.description + ":" + Object.getOwnPropertyNames(Symbol).includes("toStringTag");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '[object Velo]:Symbol.toStringTag:true'
}

fn test_runtime_object_prototype_to_locale_string_alias_seed() {
	result := run('var o = {}; o[Symbol.toStringTag] = "Velo"; ({}).toLocaleString() + ":" + o.toLocaleString();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '[object Object]:[object Velo]'
}

fn test_runtime_in_operator_sees_live_object_prototype_array_accessor() {
	source := 'Object.defineProperty(Object.prototype, "2", { get: function() { return 4; }, configurable: true }); var array = [, , ,]; var out = ("2" in array) + ":" + array.hasOwnProperty("2") + ":" + array[2]; delete Object.prototype[2]; out;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:false:4'
}

fn test_runtime_in_operator_accepts_exotic_object_prototypes() {
	source := 'var values = [("exec" in /x/), ("getTime" in new Date(0)), ("then" in Promise.resolve(1)), ("size" in new Set()), ("get" in new Map())]; values.join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:true:true:true'
}
