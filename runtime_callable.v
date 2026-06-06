module veloscript_core

fn is_callable(value Value) bool {
	if value.kind == .proxy {
		return is_callable(proxy_target(value))
	}
	return value.kind == .func || value.kind == .native_func
}
