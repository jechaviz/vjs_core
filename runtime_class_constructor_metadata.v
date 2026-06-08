module veloscript_core

const class_explicit_constructor_key = '__veloscript_class_explicit_constructor__'
const super_constructor_called_key = '__veloscript_super_constructor_called__'

fn class_has_explicit_constructor(stmt Stmt) bool {
	return stmt.mode == 'constructor'
}

fn class_constructor_is_explicit(func Value) bool {
	marker := func.hidden[class_explicit_constructor_key] or { return false }
	return marker.truthy()
}

fn derived_constructor_this_uninitialized(func Value, scope map[string]Value) bool {
	if !class_constructor_is_derived(func) || !class_constructor_is_explicit(func) {
		return false
	}
	marker := scope[super_constructor_called_key] or { return true }
	return !marker.truthy()
}

fn (mut runtime Runtime) assign_super_constructed_this(value Value) {
	runtime.assign_name('this', value)
	runtime.assign_name(super_constructor_called_key, bool_value(true))
}
