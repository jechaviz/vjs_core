module vjs_core

fn bg_title(r RunResult) string {
	for op in r.ops {
		if op.kind == .set_title {
			return op.value
		}
	}
	return ''
}

fn bg_eval(src string) RunResult {
	return eval(EvalRequest{
		source: src
		url:    'https://e/'
	}, RuntimePolicy{ max_source_bytes: 8192 })
}

fn test_console_methods_are_noops_and_script_continues() {
	r := bg_eval("console.log('a'); console.warn('b'); console.error('c'); console.group('g'); console.groupEnd(); document.title = 'after';")
	assert r.ok, r.error
	assert bg_title(r) == 'after', bg_title(r)
}

fn test_console_member_returns_undefined() {
	r := bg_eval("document.title = '' + (typeof console.log) + ':' + (console.log('x') === undefined);")
	assert r.ok, r.error
	assert bg_title(r) == 'function:true', bg_title(r)
}

fn test_btoa_atob_roundtrip() {
	r := bg_eval("document.title = atob(btoa('hello world'));")
	assert r.ok, r.error
	assert bg_title(r) == 'hello world', bg_title(r)
}

fn test_navigator_useragent_present() {
	r := bg_eval("document.title = (navigator.userAgent.indexOf('Velobrowser') >= 0) ? 'yes' : 'no';")
	assert r.ok, r.error
	assert bg_title(r) == 'yes', bg_title(r)
}

fn test_navigator_language_and_online() {
	r := bg_eval("document.title = navigator.language + '|' + navigator.onLine;")
	assert r.ok, r.error
	assert bg_title(r) == 'es-MX|true', bg_title(r)
}

fn test_location_fields() {
	r := bg_eval("document.title = '' + (typeof location.href);")
	assert r.ok, r.error
	assert bg_title(r) == 'string', bg_title(r)
}

fn test_localstorage_unset_is_null_and_setitem_noops() {
	r := bg_eval("localStorage.setItem('k', 'v'); document.title = '' + localStorage.getItem('missing');")
	assert r.ok, r.error
	assert bg_title(r) == 'null', bg_title(r)
}

fn test_history_pushstate_is_callable() {
	r := bg_eval("history.pushState({}, '', '/next'); history.replaceState(null, ''); document.title = 'ok' + history.length;")
	assert r.ok, r.error
	assert bg_title(r) == 'ok1', bg_title(r)
}

fn test_performance_now_is_number() {
	r := bg_eval("document.title = typeof performance.now();")
	assert r.ok, r.error
	assert bg_title(r) == 'number', bg_title(r)
}

fn test_crypto_random_uuid_is_string() {
	r := bg_eval("var u = crypto.randomUUID(); document.title = (typeof u) + ':' + (u.length === 36);")
	assert r.ok, r.error
	assert bg_title(r) == 'string:true', bg_title(r)
}

fn test_crypto_get_random_values_returns_arg() {
	r := bg_eval("var a = [1,2,3]; var b = crypto.getRandomValues(a); document.title = '' + (b === a);")
	assert r.ok, r.error
	assert bg_title(r) == 'true', bg_title(r)
}

fn test_request_animation_frame_returns_number_and_clear_noop() {
	r := bg_eval("var id = requestAnimationFrame(function(){}); clearTimeout(1); cancelAnimationFrame(id); document.title = typeof id;")
	assert r.ok, r.error
	assert bg_title(r) == 'number', bg_title(r)
}

fn test_confirm_false_prompt_null() {
	r := bg_eval("document.title = '' + confirm('?') + '|' + prompt('?');")
	assert r.ok, r.error
	assert bg_title(r) == 'false|null', bg_title(r)
}

fn test_window_member_access_to_globals() {
	r := bg_eval("window.console.log('via window'); document.title = (typeof window.localStorage) + ',' + (typeof window.btoa);")
	assert r.ok, r.error
	assert bg_title(r) == 'object,function', bg_title(r)
}
