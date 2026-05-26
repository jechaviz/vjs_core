module veloscript_core

fn (mut runtime Runtime) array_flat(base Value, args []Expr) !Value {
	runtime.array_filter_species_preflight(base)!
	if runtime.throwing {
		return undefined_value()
	}
	depth := if args.len == 0 {
		1
	} else {
		depth_value := runtime.eval_expr(args[0])!
		if depth_value.kind == .undefined { 1 } else { array_flat_depth_from_number(to_number(depth_value)) }
	}
	mut out := []Value{}
	flatten_items(base.items, if depth < 0 { 0 } else { depth }, mut out)
	return array_value(out)
}

fn flatten_items(items []Value, depth int, mut out []Value) {
	for item in items {
		if item.kind == .array && depth > 0 {
			flatten_items(item.items, depth - 1, mut out)
		} else {
			out << item
		}
	}
}
