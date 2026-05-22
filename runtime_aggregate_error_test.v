module veloscript_core

fn test_runtime_aggregate_error_constructor_fields() {
	result := run('var cause = new Error("root"); var err = new AggregateError(["a", "b"], "outer", {cause: cause}); err.name + ":" + err.message + ":" + err.errors.join("-") + ":" + err.cause.message + ":" + Error.isError(err);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'AggregateError:outer:a-b:root:true'
}

fn test_runtime_aggregate_error_call_and_instanceof() {
	result := run('var err = AggregateError(["x"], "bad"); typeof AggregateError + ":" + err.toString() + ":" + (err instanceof AggregateError) + ":" + (err instanceof Error);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'function:AggregateError: bad:true:true'
}

fn test_runtime_aggregate_error_accepts_string_iterable() {
	result := run('var err = new AggregateError("xy"); err.message + ":" + err.errors.join("-") + ":" + Object.getOwnPropertyNames(err).includes("errors");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == ':x-y:true'
}
