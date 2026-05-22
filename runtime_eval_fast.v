module veloscript_core

struct EvalFastValue {
	handled bool
	value   Value
}

fn eval_fast_regexp_literal(source string) EvalFastValue {
	if source.len < 2 || source[0] != `/` {
		return EvalFastValue{}
	}
	pattern, flags, next := read_regexp_literal(source, 0) or { return EvalFastValue{} }
	if next != source.len {
		return EvalFastValue{}
	}
	return EvalFastValue{
		handled: true
		value:   regexp_value(pattern, flags)
	}
}
