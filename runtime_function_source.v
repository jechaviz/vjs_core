module veloscript_core

fn function_with_parsed_source(value Value, source string) Value {
	if source == '' {
		return value
	}
	return function_with_source_text(value, source)
}
