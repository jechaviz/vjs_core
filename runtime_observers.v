module vjs_core

// Safe no-op stubs for the *Observer constructors (MutationObserver,
// IntersectionObserver, ResizeObserver, PerformanceObserver). The engine has no
// live mutation/layout/intersection feedback to drive real callbacks, but many
// real-site scripts construct one and immediately call observe()/disconnect();
// without these they aborted with "new target is not a constructor". The stub
// returns an object whose methods are no-ops (takeRecords yields an empty list).
const observer_constructor_names = ['MutationObserver', 'IntersectionObserver',
	'ResizeObserver', 'PerformanceObserver']

fn is_observer_constructor(name string) bool {
	return name in observer_constructor_names
}

fn noop_observer_value() Value {
	mut fields := map[string]Value{}
	fields['observe'] = native_function_value('Observer.observe', 0)
	fields['disconnect'] = native_function_value('Observer.disconnect', 0)
	fields['unobserve'] = native_function_value('Observer.unobserve', 0)
	fields['takeRecords'] = native_function_value('Observer.takeRecords', 0)
	return object_value_with_text(fields, 'Observer')
}

fn is_observer_native(name string) bool {
	return name.starts_with('Observer.')
}

fn (mut runtime Runtime) call_observer_native(name string) Value {
	if name == 'Observer.takeRecords' {
		return array_value([]Value{})
	}
	return undefined_value()
}
