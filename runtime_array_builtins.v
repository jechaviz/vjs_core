module veloscript_core

fn (mut runtime Runtime) call_array_static(name string, args []Expr) !Value {
	match name {
		'from' {
			if args.len == 0 {
				return array_value([])
			}
			return array_value(iterable_items(runtime.eval_expr(args[0])!)!)
		}
		'of' {
			return array_value(runtime.eval_argument_values(args)!)
		}
		'isArray' {
			if args.len == 0 {
				return bool_value(false)
			}
			return bool_value(runtime.eval_expr(args[0])!.kind == .array)
		}
		else {
			return error('unsupported Array.${name}')
		}
	}
}

fn (mut runtime Runtime) call_array_member(target Expr, base Value, args []Expr) !Value {
	match target.value {
		'push' {
			if target.args[0].kind != .identifier {
				return error('array push requires assignable receiver')
			}
			mut items := base.items.clone()
			items << runtime.eval_argument_values(args)!
			runtime.assign_name(target.args[0].value, array_value(items))
			return number_value(items.len)
		}
		'pop' {
			if target.args[0].kind != .identifier {
				return error('array pop requires assignable receiver')
			}
			mut items := base.items.clone()
			value := if items.len == 0 { undefined_value() } else { items[items.len - 1] }
			if items.len > 0 {
				items.delete(items.len - 1)
			}
			runtime.assign_name(target.args[0].value, array_value(items))
			return value
		}
		'shift' {
			if target.args[0].kind != .identifier {
				return error('array shift requires assignable receiver')
			}
			mut items := base.items.clone()
			value := if items.len == 0 { undefined_value() } else { items[0] }
			if items.len > 0 {
				items.delete(0)
			}
			runtime.assign_name(target.args[0].value, array_value(items))
			return value
		}
		'unshift' {
			if target.args[0].kind != .identifier {
				return error('array unshift requires assignable receiver')
			}
			mut items := runtime.eval_argument_values(args)!
			items << base.items
			runtime.assign_name(target.args[0].value, array_value(items))
			return number_value(items.len)
		}
		'join' {
			sep := if args.len > 0 { runtime.eval_expr(args[0])!.display() } else { ',' }
			return string_value(base.items.map(it.display()).join(sep))
		}
		'slice' {
			start := if args.len > 0 { int(runtime.eval_expr(args[0])!.number) } else { 0 }
			end := if args.len > 1 {
				int(runtime.eval_expr(args[1])!.number)
			} else {
				base.items.len
			}
			from := clamp_index(start, base.items.len)
			to := clamp_index(end, base.items.len)
			if to < from {
				return array_value([])
			}
			return array_value(base.items[from..to])
		}
		'map' {
			callback := runtime.array_callback(args)!
			mut mapped := []Value{cap: base.items.len}
			for index, item in base.items {
				mapped << runtime.call_user_function_values(callback, [
					item,
					number_value(index),
					array_value(base.items),
				], undefined_value(), false)!
			}
			return array_value(mapped)
		}
		'filter' {
			callback := runtime.array_callback(args)!
			mut filtered := []Value{}
			for index, item in base.items {
				keep := runtime.call_user_function_values(callback, [
					item,
					number_value(index),
					array_value(base.items),
				], undefined_value(), false)!
				if keep.truthy() {
					filtered << item
				}
			}
			return array_value(filtered)
		}
		'forEach' {
			callback := runtime.array_callback(args)!
			for index, item in base.items {
				runtime.call_user_function_values(callback, [
					item,
					number_value(index),
					array_value(base.items),
				], undefined_value(), false)!
			}
			return undefined_value()
		}
		'some' {
			callback := runtime.array_callback(args)!
			for index, item in base.items {
				if runtime.call_user_function_values(callback, [
					item,
					number_value(index),
					array_value(base.items),
				], undefined_value(), false)!.truthy()
				{
					return bool_value(true)
				}
			}
			return bool_value(false)
		}
		'every' {
			callback := runtime.array_callback(args)!
			for index, item in base.items {
				if !runtime.call_user_function_values(callback, [
					item,
					number_value(index),
					array_value(base.items),
				], undefined_value(), false)!.truthy() {
					return bool_value(false)
				}
			}
			return bool_value(true)
		}
		'find' {
			callback := runtime.array_callback(args)!
			for index, item in base.items {
				if runtime.call_user_function_values(callback, [
					item,
					number_value(index),
					array_value(base.items),
				], undefined_value(), false)!.truthy()
				{
					return item
				}
			}
			return undefined_value()
		}
		'findIndex' {
			callback := runtime.array_callback(args)!
			for index, item in base.items {
				if runtime.call_user_function_values(callback, [
					item,
					number_value(index),
					array_value(base.items),
				], undefined_value(), false)!.truthy()
				{
					return number_value(index)
				}
			}
			return number_value(-1)
		}
		'flat' {
			mut flattened := []Value{}
			for item in base.items {
				if item.kind == .array {
					flattened << item.items
				} else {
					flattened << item
				}
			}
			return array_value(flattened)
		}
		'reduce' {
			callback := runtime.array_callback(args)!
			if base.items.len == 0 && args.len < 2 {
				return error('reduce of empty array with no initial value')
			}
			mut index := 0
			mut acc := if args.len > 1 {
				runtime.eval_expr(args[1])!
			} else {
				index = 1
				base.items[0]
			}
			for index < base.items.len {
				acc = runtime.call_user_function_values(callback, [
					acc,
					base.items[index],
					number_value(index),
					array_value(base.items),
				], undefined_value(), false)!
				index++
			}
			return acc
		}
		'includes' {
			needle := if args.len > 0 { runtime.eval_expr(args[0])! } else { undefined_value() }
			for item in base.items {
				if strict_equal(item, needle) {
					return bool_value(true)
				}
			}
			return bool_value(false)
		}
		'indexOf' {
			needle := if args.len > 0 { runtime.eval_expr(args[0])! } else { undefined_value() }
			for index, item in base.items {
				if strict_equal(item, needle) {
					return number_value(index)
				}
			}
			return number_value(-1)
		}
		else {
			return error('unsupported Array.prototype.${target.value}')
		}
	}
}

fn (mut runtime Runtime) array_callback(args []Expr) !Value {
	if args.len == 0 {
		return error('array callback required')
	}
	callback := runtime.eval_expr(args[0])!
	if callback.kind != .func {
		return error('array callback must be a function')
	}
	return callback
}
