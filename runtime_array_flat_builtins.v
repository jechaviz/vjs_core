module veloscript_core

fn (mut runtime Runtime) array_flat(base Value, args []Expr) !Value {
	depth := if args.len > 0 { int(to_number(runtime.eval_expr(args[0])!)) } else { 1 }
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
