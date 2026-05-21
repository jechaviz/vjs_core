module veloscript_core

fn is_set_composition_method(name string) bool {
	return name == 'union' || name == 'intersection' || name == 'difference'
		|| name == 'symmetricDifference' || name == 'isSubsetOf' || name == 'isSupersetOf'
		|| name == 'isDisjointFrom'
}

fn (mut runtime Runtime) call_set_composition_member(name string, base Value, args []Expr) !Value {
	other := runtime.set_composition_arg(args)!
	match name {
		'union' {
			return set_value(set_union_items(base.items, other.items))
		}
		'intersection' {
			return set_value(set_intersection_items(base.items, other.items))
		}
		'difference' {
			return set_value(set_difference_items(base.items, other.items))
		}
		'symmetricDifference' {
			return set_value(set_symmetric_difference_items(base.items, other.items))
		}
		'isSubsetOf' {
			return bool_value(set_is_subset(base.items, other.items))
		}
		'isSupersetOf' {
			return bool_value(set_is_subset(other.items, base.items))
		}
		'isDisjointFrom' {
			return bool_value(set_is_disjoint(base.items, other.items))
		}
		else {
			return error('unsupported Set.prototype.${name}')
		}
	}
}

fn (mut runtime Runtime) set_composition_arg(args []Expr) !Value {
	if args.len == 0 {
		return error('Set composition requires a Set argument')
	}
	other := runtime.eval_expr(args[0])!
	if other.kind != .set {
		return error('Set composition requires a Set argument')
	}
	return other
}

fn set_union_items(left []Value, right []Value) []Value {
	mut items := left.clone()
	for item in right {
		set_insert(mut items, item)
	}
	return items
}

fn set_intersection_items(left []Value, right []Value) []Value {
	mut items := []Value{}
	for item in left {
		if set_index(right, item) >= 0 {
			items << item
		}
	}
	return items
}

fn set_difference_items(left []Value, right []Value) []Value {
	mut items := []Value{}
	for item in left {
		if set_index(right, item) < 0 {
			items << item
		}
	}
	return items
}

fn set_symmetric_difference_items(left []Value, right []Value) []Value {
	mut items := set_difference_items(left, right)
	for item in right {
		if set_index(left, item) < 0 {
			set_insert(mut items, item)
		}
	}
	return items
}

fn set_is_subset(left []Value, right []Value) bool {
	for item in left {
		if set_index(right, item) < 0 {
			return false
		}
	}
	return true
}

fn set_is_disjoint(left []Value, right []Value) bool {
	for item in left {
		if set_index(right, item) >= 0 {
			return false
		}
	}
	return true
}
