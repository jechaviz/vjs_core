module veloscript_core

fn test_runtime_error_constructor_message_and_to_string() {
	result := run('var err = new Error("boom"); err.name + ":" + err.message + ":" + err.toString();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'Error:boom:Error: boom'
}

fn test_runtime_error_call_without_new() {
	result := run('var err = Error("boom"); err.name + ":" + err.message;', empty_dom(),
		strict_policy())
	assert result.ok
	assert result.value.display() == 'Error:boom'
}

fn test_runtime_error_to_string_omits_empty_name_separator() {
	result := run('var err = new Error("boom"); err.name = ""; err.toString();', empty_dom(),
		strict_policy())
	assert result.ok
	assert result.value.display() == 'boom'
}

fn test_runtime_throw_new_error_catch_message() {
	result := run('try { throw new Error("bad"); } catch (err) { err.message; }', empty_dom(),
		strict_policy())
	assert result.ok
	assert result.value.display() == 'bad'
}

fn test_runtime_error_instanceof() {
	result := run('new Error("bad") instanceof Error;', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}
