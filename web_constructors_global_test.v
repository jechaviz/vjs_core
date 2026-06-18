module vjs_core

fn wc_run(src string) RunResult {
	return eval(EvalRequest{ source: src, url: 'https://e/' }, RuntimePolicy{ max_source_bytes: 8192 })
}

fn wc_title(r RunResult) string {
	for op in r.ops {
		if op.kind == .set_title {
			return op.value
		}
	}
	return ''
}

// typeof must report 'function' now that the constructors are bound globals.
fn test_web_constructor_typeof_is_function() {
	r := wc_run('document.title = [typeof URL, typeof URLSearchParams, typeof TextEncoder, typeof TextDecoder, typeof MutationObserver, typeof IntersectionObserver, typeof ResizeObserver, typeof Event, typeof CustomEvent, typeof AbortController].join(",");')
	assert r.ok, r.error
	assert wc_title(r) == 'function,function,function,function,function,function,function,function,function,function', wc_title(r)
}

// `'X' in window` feature-detection must pass.
fn test_web_constructor_in_window() {
	r := wc_run("document.title = ('URL' in window) + ',' + ('IntersectionObserver' in window) + ',' + ('AbortController' in globalThis);")
	assert r.ok, r.error
	assert wc_title(r) == 'true,true,true', wc_title(r)
}

// `new X()` must still route to the native stub (regression guard).
fn test_web_constructor_new_url_still_works() {
	r := wc_run("var u = new URL('https://a.b/p?x=1'); document.title = u.searchParams.get('x');")
	assert r.ok, r.error
	assert wc_title(r) == '1', wc_title(r)
}

// Combined: feature-detect then take the native path.
fn test_web_constructor_feature_detect_then_use() {
	r := wc_run("var out = ''; if (typeof URL === 'function') { out = new URL('https://a.b/p?x=1').searchParams.get('x'); } document.title = out;")
	assert r.ok, r.error
	assert wc_title(r) == '1', wc_title(r)
}

// A bare call (without `new`) should throw a TypeError mentioning new.
fn test_web_constructor_bare_call_throws_requires_new() {
	r := wc_run("var name = ''; try { URL('https://a.b/'); } catch (e) { name = e.name; } document.title = name;")
	assert r.ok, r.error
	assert wc_title(r) == 'TypeError', wc_title(r)
}

// `new X` without parens still reaches the stub.
fn test_web_constructor_new_without_parens() {
	r := wc_run('var p = new URLSearchParams; document.title = typeof p.get;')
	assert r.ok, r.error
	assert wc_title(r) == 'function', wc_title(r)
}
