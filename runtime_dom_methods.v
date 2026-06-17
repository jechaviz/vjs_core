module vjs_core

// call_dom_node_member dispatches method calls on a DOM element value
// (e.g. el.setAttribute(...), el.getAttribute(...), el.addEventListener(...)).
// Mutations are recorded as DomOp entries the host applies to the live document;
// reads resolve against the current DOM snapshot.
fn (mut runtime Runtime) call_dom_node_member(method string, base Value, args []Expr) !Value {
	match method {
		'setAttribute' {
			name := runtime.eval_expr(args[0])!.display()
			value := runtime.eval_expr(args[1])!.display()
			runtime.ops << dom_op(.set_attr, base.selector, name, value, 0)
			return null_value()
		}
		'getAttribute' {
			name := runtime.eval_expr(args[0])!.display()
			node := runtime.dom.find(base.selector) or { return null_value() }
			if attr := node.attrs[name] {
				return string_value(attr)
			}
			return null_value()
		}
		'removeAttribute' {
			name := runtime.eval_expr(args[0])!.display()
			runtime.ops << dom_op(.remove_attr, base.selector, name, '', 0)
			return null_value()
		}
		'hasAttribute' {
			name := runtime.eval_expr(args[0])!.display()
			node := runtime.dom.find(base.selector) or { return bool_value(false) }
			return bool_value(name in node.attrs)
		}
		'matches' {
			selector := runtime.eval_expr(args[0])!.display()
			node := runtime.dom.find(base.selector) or { return bool_value(false) }
			return bool_value(selector_matches(node, selector.trim_space()))
		}
		'addEventListener' {
			if !runtime.policy.allow_events {
				return error('events blocked by policy')
			}
			event_name := runtime.eval_expr(args[0])!.display()
			runtime.ops << dom_op(.add_event, base.selector, event_name, 'callback', 0)
			return null_value()
		}
		else {
			return runtime.throw_type_error('${method} is not callable')
		}
	}
}
