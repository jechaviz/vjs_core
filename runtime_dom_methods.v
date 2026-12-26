module vjs_core

struct DocumentCallResult {
	handled bool
	value   Value
}

fn handled_document_call(value Value) DocumentCallResult {
	return DocumentCallResult{
		handled: true
		value:   value
	}
}

// call_document_member dispatches DOM lookup methods on the global `document`
// (querySelector/getElementById/querySelectorAll/getElementsBy*). Returns
// handled=false when the method is not a document DOM lookup so the caller can
// fall through to ordinary object member handling.
fn (mut runtime Runtime) call_document_member(method string, args []Expr) !DocumentCallResult {
	match method {
		'querySelector' {
			selector := runtime.eval_expr(args[0])!.display()
			if _ := runtime.dom.find(selector) {
				return handled_document_call(dom_node_value(selector))
			}
			return handled_document_call(null_value())
		}
		'getElementById' {
			selector := '#' + runtime.eval_expr(args[0])!.display()
			if _ := runtime.dom.find(selector) {
				return handled_document_call(dom_node_value(selector))
			}
			return handled_document_call(null_value())
		}
		'querySelectorAll' {
			selector := runtime.eval_expr(args[0])!.display()
			return handled_document_call(runtime.dom_node_array(runtime.dom.find_all(selector),
				selector))
		}
		'getElementsByClassName' {
			selector := '.' + runtime.eval_expr(args[0])!.display()
			return handled_document_call(runtime.dom_node_array(runtime.dom.find_all(selector),
				selector))
		}
		'getElementsByTagName' {
			selector := runtime.eval_expr(args[0])!.display().to_lower()
			return handled_document_call(runtime.dom_node_array(runtime.dom.find_all(selector),
				selector))
		}
		'getElementsByName' {
			name := runtime.eval_expr(args[0])!.display()
			// No CSS selector addresses [name]; id'd matches stay addressable via
			// dom_node_array, others are read-only by index.
			return handled_document_call(runtime.dom_node_array(runtime.dom.find_by_name(name),
				''))
		}
		'createElement' {
			tag := runtime.eval_expr(args[0])!.display().to_lower()
			// A detached element: a plain object tagged with its element name.
			// textContent/id/className/style set on it use ordinary object storage
			// and are serialized to HTML on appendChild. `style` starts as an empty
			// object so `el.style.prop = v` works via nested member assignment.
			return handled_document_call(object_value({
				created_element_tag_key: string_value(tag)
				'style':                 object_value(map[string]Value{})
			}))
		}
		else {
			return DocumentCallResult{}
		}
	}
}

// dom_node_array wraps matched nodes as an array of element values, addressing
// id'd nodes individually so later reads/mutations target the right element.
fn (runtime Runtime) dom_node_array(matches []DomNode, fallback_selector string) Value {
	mut items := []Value{cap: matches.len}
	for node in matches {
		node_selector := if node.id != '' { '#' + node.id } else { fallback_selector }
		items << dom_node_value(node_selector)
	}
	return array_value(items)
}

// css_property_name converts a JS style property (camelCase, e.g.
// backgroundColor) to its CSS form (kebab-case, e.g. background-color).
// Already-kebab names pass through unchanged.
fn css_property_name(js_name string) string {
	mut out := []u8{cap: js_name.len + 4}
	for c in js_name {
		if c >= `A` && c <= `Z` {
			out << `-`
			out << c + 32
		} else {
			out << c
		}
	}
	return out.bytestr()
}

// document_element_value resolves the `document.body` / `document.documentElement`
// accessors to the matching element value, or none for any other property (so
// the caller falls through to ordinary member reading).
fn (runtime Runtime) document_element_value(name string) ?Value {
	selector := match name {
		'body' { 'body' }
		'documentElement' { 'html' }
		else { return none }
	}
	if _ := runtime.dom.find(selector) {
		return dom_node_value(selector)
	}
	return none
}

// read_dom_node_member resolves a property read on a DOM element value against
// the live snapshot (textContent/className/id/tagName/value/innerHTML), or
// returns the classList/style handle. Unknown names yield undefined.
fn (runtime Runtime) read_dom_node_member(selector string, name string) Value {
	match name {
		'classList' {
			return class_list_value(selector)
		}
		'style' {
			return dom_style_value(selector)
		}
		'dataset' {
			return dom_dataset_value(selector)
		}
		'textContent' {
			node := runtime.dom.find(selector) or { return undefined_value() }
			return string_value(node.text)
		}
		'innerHTML' {
			// Snapshot stores rendered text, not raw markup; return it as the best
			// available approximation of the inner content.
			node := runtime.dom.find(selector) or { return string_value('') }
			return string_value(node.text)
		}
		'className' {
			node := runtime.dom.find(selector) or { return string_value('') }
			return string_value(node.classes.join(' '))
		}
		'id' {
			node := runtime.dom.find(selector) or { return string_value('') }
			return string_value(node.id)
		}
		'tagName' {
			node := runtime.dom.find(selector) or { return undefined_value() }
			return string_value(node.tag.to_upper())
		}
		'value' {
			node := runtime.dom.find(selector) or { return string_value('') }
			return string_value(node.attrs['value'] or { '' })
		}
		'children' {
			return runtime.dom_children_value(selector)
		}
		'childElementCount' {
			return number_value(runtime.dom.element_children(runtime.dom.find_index(selector)).len)
		}
		'firstElementChild' {
			return runtime.dom_relative_value(runtime.dom.first_element_child(runtime.dom.find_index(selector)))
		}
		'lastElementChild' {
			return runtime.dom_relative_value(runtime.dom.last_element_child(runtime.dom.find_index(selector)))
		}
		'nextElementSibling' {
			return runtime.dom_relative_value(runtime.dom.next_element_sibling(runtime.dom.find_index(selector)))
		}
		'previousElementSibling' {
			return runtime.dom_relative_value(runtime.dom.previous_element_sibling(runtime.dom.find_index(selector)))
		}
		'parentElement', 'parentNode' {
			index := runtime.dom.find_index(selector)
			if index < 0 || index >= runtime.dom.nodes.len {
				return null_value()
			}
			return runtime.dom_relative_value(runtime.dom.nodes[index].parent_index)
		}
		else {
			return undefined_value()
		}
	}
}

// dom_relative_value wraps a related node index as an element value addressed by
// a stable selector, or null when the index is out of range (no such relative).
fn (runtime Runtime) dom_relative_value(index int) Value {
	if index < 0 || index >= runtime.dom.nodes.len {
		return null_value()
	}
	return dom_node_value(runtime.dom.node_selector(index))
}

// dom_children_value returns the element children of `selector` as an array of
// element values, each addressed by a stable selector so subsequent
// reads/mutations retarget the right child.
fn (runtime Runtime) dom_children_value(selector string) Value {
	index := runtime.dom.find_index(selector)
	if index < 0 || index >= runtime.dom.nodes.len {
		return array_value([]Value{})
	}
	mut items := []Value{cap: runtime.dom.nodes[index].child_indices.len}
	for child_index in runtime.dom.nodes[index].child_indices {
		if child_index >= 0 && child_index < runtime.dom.nodes.len {
			items << dom_node_value(runtime.dom.node_selector(child_index))
		}
	}
	return array_value(items)
}

// dom_style_property reads one inline-style declaration from the element's
// snapshot `style` attribute. `js_name` is the JS property (camelCase); it is
// matched against the CSS (kebab) declaration name. Returns '' when absent.
fn (runtime Runtime) dom_style_property(selector string, js_name string) string {
	node := runtime.dom.find(selector) or { return '' }
	style := node.attrs['style'] or { return '' }
	target := css_property_name(js_name)
	for decl in style.split(';') {
		clean := decl.trim_space()
		if clean == '' {
			continue
		}
		name := clean.all_before(':').trim_space().to_lower()
		if name == target {
			return clean.all_after_first(':').trim_space()
		}
	}
	return ''
}

// dom_dataset_property reads el.dataset.<jsName> from the element's snapshot,
// mapping the camelCase JS key to its data-* attribute (fooBar -> data-foo-bar).
fn (runtime Runtime) dom_dataset_property(selector string, js_name string) string {
	node := runtime.dom.find(selector) or { return '' }
	return node.attrs['data-${css_property_name(js_name)}'] or { '' }
}

// dataset_attr_name maps a dataset JS key to its data-* attribute name.
fn dataset_attr_name(js_name string) string {
	return 'data-${css_property_name(js_name)}'
}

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
		'addEventListener', 'removeEventListener', 'dispatchEvent' {
			result := runtime.call_event_target_method(method, base, args)!
			if result.handled {
				return result.value
			}
			return undefined_value()
		}
		'appendChild' {
			child := runtime.eval_expr(args[0])!
			html := serialize_created_element(child) or {
				return runtime.throw_type_error('appendChild expects a created element')
			}
			runtime.ops << dom_op(.append_child, base.selector, 'appendChild', html, 0)
			return child
		}
		'insertAdjacentHTML' {
			// position arg (beforebegin/afterbegin/beforeend/afterend) + raw HTML.
			// Reuse append_child: exact for beforeend/afterbegin (child inserts);
			// best-effort for the sibling positions (snapshot has no parent links).
			html := runtime.eval_expr(args[1])!.display()
			runtime.ops << dom_op(.append_child, base.selector, 'insertAdjacentHTML', html,
				0)
			return undefined_value()
		}
		'remove' {
			// el.remove(): drop the element (and its subtree) from the document.
			runtime.ops << dom_op(.remove_node, base.selector, 'remove', '', 0)
			return undefined_value()
		}
		'removeChild' {
			// parent.removeChild(child): detach the child by its own selector.
			child := runtime.eval_expr(args[0])!
			if child.kind == .dom_node {
				runtime.ops << dom_op(.remove_node, child.selector, 'removeChild', '', 0)
			}
			return child
		}
		'insertBefore' {
			// parent.insertBefore(newNode, refNode): insert newNode before refNode.
			// A null refNode appends (spec behavior), which we route through the
			// parent selector as append_child so it lands at the end.
			new_node := runtime.eval_expr(args[0])!
			html := serialize_created_element(new_node) or {
				return runtime.throw_type_error('insertBefore expects a created element')
			}
			ref := if args.len > 1 { runtime.eval_expr(args[1])! } else { null_value() }
			if ref.kind == .dom_node {
				// Anchor the insertion at the reference element's selector.
				runtime.ops << dom_op(.insert_before, ref.selector, 'insertBefore', html,
					0)
			} else {
				runtime.ops << dom_op(.append_child, base.selector, 'insertBefore', html,
					0)
			}
			return new_node
		}
		'replaceChild' {
			// parent.replaceChild(newNode, oldNode): swap oldNode for newNode in place.
			new_node := runtime.eval_expr(args[0])!
			old_node := runtime.eval_expr(args[1])!
			html := serialize_created_element(new_node) or {
				return runtime.throw_type_error('replaceChild expects a created element')
			}
			if old_node.kind == .dom_node {
				runtime.ops << dom_op(.replace_child, old_node.selector, 'replaceChild',
					html, 0)
			}
			return old_node
		}
		else {
			return runtime.throw_type_error('${method} is not callable')
		}
	}
}

// created_element_tag_key marks the object returned by document.createElement
// with its tag name (see serialize_created_element).
const created_element_tag_key = '__velo_element_tag'

// created_element_attr_prefix namespaces attributes set via setAttribute on a
// detached element so serialize_created_element can find them.
const created_element_attr_prefix = '__velo_attr_'

// is_created_element reports whether `value` is a detached element produced by
// document.createElement.
fn is_created_element(value Value) bool {
	return value.kind == .object && object_property_lookup(value, created_element_tag_key).kind == .str
}

// created_attr_key returns the storage field key for a setAttribute(name, ...).
fn created_attr_key(name string) string {
	return created_element_attr_prefix + name
}

// created_element_children_key accumulates serialized HTML of children appended
// to a detached element before it is itself inserted into the DOM.
const created_element_children_key = '__velo_children'

// call_created_element_member dispatches mutating methods on a detached element
// (setAttribute, appendChild). It rebuilds the element value and rebinds the
// source identifier so later reads/serialization see the change. Returns
// handled=false for any other method.
fn (mut runtime Runtime) call_created_element_member(target Expr, base Value, args []Expr) !DocumentCallResult {
	match target.value {
		'setAttribute' {
			name := runtime.eval_expr(args[0])!.display()
			val := runtime.eval_expr(args[1])!.display()
			updated := runtime.value_with_assigned_own_property(base, created_attr_key(name),
				string_value(val))!
			runtime.rebind_created_element(target, updated)
			return handled_document_call(null_value())
		}
		'appendChild' {
			child := runtime.eval_expr(args[0])!
			child_html := serialize_created_element(child) or { return handled_document_call(child) }
			existing := object_property_lookup(base, created_element_children_key)
			combined := if existing.kind == .str { existing.text + child_html } else { child_html }
			updated := runtime.value_with_assigned_own_property(base, created_element_children_key,
				string_value(combined))!
			runtime.rebind_created_element(target, updated)
			return handled_document_call(child)
		}
		else {
			return DocumentCallResult{}
		}
	}
}

fn (mut runtime Runtime) rebind_created_element(target Expr, updated Value) {
	if target.args[0].kind == .identifier {
		runtime.assign_name(target.args[0].value, updated)
	}
}

// serialize_created_element renders a detached element (from createElement, with
// textContent/id/className set via ordinary property assignment) to an HTML
// string, or none when the value is not a created element.
fn serialize_created_element(child Value) ?string {
	tag_value := object_property_lookup(child, created_element_tag_key)
	if tag_value.kind != .str || tag_value.text == '' {
		return none
	}
	tag := tag_value.text
	id := created_element_attr(child, 'id')
	class := created_element_attr(child, 'className')
	text := created_element_attr(child, 'textContent')
	style := created_element_style(child)
	mut attrs := ''
	if id != '' {
		attrs += ' id="${id}"'
	}
	if class != '' {
		attrs += ' class="${class}"'
	}
	if style != '' {
		attrs += ' style="${style}"'
	}
	// Generic attributes set via setAttribute (data-*, href, src, ...).
	for name, value in child.fields {
		if name.starts_with(created_element_attr_prefix) && value.kind == .str {
			attrs += ' ${name[created_element_attr_prefix.len..]}="${value.text}"'
		}
	}
	// Nested children appended before this element entered the DOM.
	children := object_property_lookup(child, created_element_children_key)
	inner := if children.kind == .str { text + children.text } else { text }
	return '<${tag}${attrs}>${inner}</${tag}>'
}

// created_element_style serializes the detached element's `style` sub-object
// (set via el.style.<prop> = v) to a CSS declaration string, converting each
// camelCase property name to kebab-case.
fn created_element_style(child Value) string {
	style := object_property_lookup(child, 'style')
	if style.kind != .object {
		return ''
	}
	mut decls := []string{}
	for name, value in style.fields {
		if value.kind == .str {
			decls << '${css_property_name(name)}: ${value.text}'
		}
	}
	return decls.join('; ')
}

fn created_element_attr(child Value, key string) string {
	value := object_property_lookup(child, key)
	if value.kind == .str {
		return value.text
	}
	return ''
}
