module veloscript_core

fn (mut runtime Runtime) array_splice(target Expr, base Value, args []Expr) !Value {
	receiver := array_receiver_name(target, 'splice')!
	length := base.items.len
	start := if args.len > 0 { int(to_number(runtime.eval_expr(args[0])!)) } else { 0 }
	actual_start := clamp_index(start, length)
	delete_count := splice_delete_count(mut runtime, args, length, actual_start)!
	insert_items := if args.len > 2 { runtime.eval_argument_values(args[2..])! } else { []Value{} }
	removed := base.items[actual_start..actual_start + delete_count]
	mut items := []Value{cap: length - delete_count + insert_items.len}
	items << base.items[..actual_start]
	items << insert_items
	items << base.items[actual_start + delete_count..]
	runtime.assign_name(receiver, array_value(items))
	return array_value(removed)
}

fn splice_delete_count(mut runtime Runtime, args []Expr, length int, start int) !int {
	if args.len == 0 {
		return 0
	}
	if args.len == 1 {
		return length - start
	}
	requested := int(to_number(runtime.eval_expr(args[1])!))
	if requested < 0 {
		return 0
	}
	available := length - start
	if requested > available {
		return available
	}
	return requested
}
