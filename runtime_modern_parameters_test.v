module vjs_core

fn test_runtime_arrow_parameter_destructuring_with_defaults() {
	result := run('var pick = ({name} = {name: "default"}) => name; pick({name: "Velo"}) + ":" + pick();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'Velo:default'
}

fn test_runtime_class_method_parameter_destructuring() {
	result := run('class Formatter { label({name}, [score]) { return name + ":" + score; } } var f = new Formatter(); f.label({name: "JS"}, [9]);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'JS:9'
}

fn test_runtime_object_method_parameter_destructuring() {
	result := run('var o = {label({name}, [score]) { return name + ":" + score; }}; o.label({name: "Obj"}, [8]);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'Obj:8'
}

fn test_runtime_json_parse_reads_objects_arrays_and_primitives() {
	result := run('var data = JSON.parse("{\\"name\\":\\"Velo\\",\\"nums\\":[1,2],\\"flag\\":true,\\"none\\":null}"); data.name + ":" + data.nums[1] + ":" + data.flag + ":" + (data.none === null);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'Velo:2:true:true'
}

fn test_runtime_json_parse_unicode_and_control_escapes() {
	result := run('var controls = JSON.parse("\\"\\\\b\\\\f\\\\n\\""); JSON.parse("\\"\\\\u0056\\\\u0065\\\\u006c\\\\u006f\\"") + ":" + (JSON.parse("\\"\\\\uD83D\\\\uDE00\\"") === String.fromCodePoint(128512)) + ":" + controls.charCodeAt(0) + ":" + controls.charCodeAt(1) + ":" + controls.charCodeAt(2);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'Velo:true:8:12:10'
}

fn test_runtime_json_stringify_serializes_nested_values() {
	result := run('JSON.stringify({b: [2, true, null], a: "x"});', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '{"b":[2,true,null],"a":"x"}' // keys keep insertion order
}
