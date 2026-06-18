module vjs_core

// Web API constructors that the engine implements via dispatch-by-name in
// new_call_target / new_identifier_target (see runtime_constructors.v). They
// were reachable through `new X()` but were NOT registered as bare global
// identifiers, so `typeof X` returned 'undefined' and `'X' in window` was
// false — real scripts that feature-detect (`if (typeof URL === 'function')`,
// `if ('IntersectionObserver' in window)`) then took a fallback path instead of
// the native one. Registering these names as global native-function values
// makes the feature-detect pass while leaving the `new X()` routing intact
// (the constructor checks in new_call_target match the identifier name before
// the value is ever evaluated).
const web_platform_constructor_names = [
	'URL',
	'URLSearchParams',
	'TextEncoder',
	'TextDecoder',
	'MutationObserver',
	'IntersectionObserver',
	'ResizeObserver',
	'PerformanceObserver',
	'Event',
	'CustomEvent',
	'AbortController',
]

fn is_web_platform_constructor_name(name string) bool {
	return name in web_platform_constructor_names
}

// The global binding value exposes the constructor as a callable native
// function so `typeof X === 'function'`. The text namespace ('Global.X') is
// shared with the other plain globals; the bare-call path detects it via
// is_web_platform_constructor_native and throws "requires 'new'".
fn web_platform_constructor_global_value(name string) Value {
	return global_native_function(name)
}

fn is_web_platform_constructor_native(text string) bool {
	return text.starts_with('Global.')
		&& text.all_after('Global.') in web_platform_constructor_names
}
