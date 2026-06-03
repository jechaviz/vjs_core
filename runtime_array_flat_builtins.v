module veloscript_core

fn (mut runtime Runtime) array_flat(base Value, args []Expr) !Value {
	depth := if args.len == 0 {
		1
	} else {
		depth_value := runtime.eval_expr(args[0])!
		if depth_value.kind == .undefined {
			1
		} else {
			depth_number := runtime.to_number_value(depth_value)!
			if runtime.throwing {
				return undefined_value()
			}
			array_flat_depth_from_number(depth_number)
		}
	}
	length := runtime.array_like_length_value(base)!
	runtime.array_filter_species_preflight(base)!
	if runtime.throwing {
		return undefined_value()
	}
	mut out := []Value{cap: runtime_array_result_initial_capacity(length)}
	runtime.flatten_array_like_items_with_length(base, if depth < 0 { 0 } else { depth }, length,
		mut out)!
	return runtime.array_filter_result(base, out)
}

fn (mut runtime Runtime) flatten_array_like_items(source Value, depth int, mut out []Value) ! {
	length := runtime.array_like_length_value(source)!
	runtime.flatten_array_like_items_with_length(source, depth, length, mut out)!
}

fn (mut runtime Runtime) flatten_array_like_items_with_length(source Value, depth int, length int, mut out []Value) ! {
	for index in 0 .. length {
		key := index.str()
		exists := if source.kind == .proxy {
			runtime.proxy_has(source, key)!
		} else {
			runtime.array_like_has_property(source, key)
		}
		if !exists {
			continue
		}
		item := runtime.array_like_index_value(source, index)!
		if depth > 0 && runtime.array_flat_should_flatten(item) {
			runtime.flatten_array_like_items(item, depth - 1, mut out)!
		} else {
			out << item
		}
	}
}

fn (runtime Runtime) array_flat_should_flatten(value Value) bool {
	if value.kind == .array {
		return !is_typed_array_value(value)
	}
	if value.kind != .proxy {
		return false
	}
	mut target := runtime.proxy_target_live(value)
	for target.kind == .proxy {
		target = runtime.proxy_target_live(target)
	}
	return target.kind == .array && !is_typed_array_value(target)
}
