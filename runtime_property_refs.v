module veloscript_core

const property_ref_prefix = '__veloscript_property_ref__:'

fn property_ref_key(property string) string {
	return property_ref_prefix + property
}

fn is_property_ref_key(key string) bool {
	return key.starts_with(property_ref_prefix)
}

fn (mut runtime Runtime) record_member_assignment_ref(target Expr, value_expr Expr) ! {
	if target.kind != .member || target.args.len == 0 || target.args[0].kind != .identifier {
		return
	}
	root := target.args[0].value
	base := runtime.lookup(root) or { return }
	if base.kind !in [.object, .func, .native_func] {
		return
	}
	mut hidden := base.hidden.clone()
	ref_key := property_ref_key(target.value)
	if value_expr.kind == .identifier {
		hidden[ref_key] = string_value(value_expr.value)
	} else {
		hidden.delete(ref_key)
	}
	runtime.assign_name(root, value_with_own_properties(base, base.fields, hidden))
}

fn (runtime Runtime) referenced_member_value(base Value, property string) ?Value {
	ref := base.hidden[property_ref_key(property)] or { return none }
	if ref.kind != .str {
		return none
	}
	return runtime.lookup(ref.text) or { return none }
}
