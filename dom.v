module vjs_core

pub struct DomNode {
pub:
	id      string
	tag     string
	text    string
	classes []string
	attrs   map[string]string
}

pub struct DomSnapshot {
pub:
	title string
	nodes []DomNode
}

pub enum DomOpKind {
	set_title
	set_text
	add_class
	remove_class
	set_attr
	remove_attr
	set_style
	set_inner_html
	append_child
	remove_node
	add_event
	timer
}

pub struct DomOp {
pub:
	kind     DomOpKind
	selector string
	name     string
	value    string
	delay_ms int
}

pub fn empty_dom() DomSnapshot {
	return DomSnapshot{}
}

pub fn (dom DomSnapshot) with_title(title string) DomSnapshot {
	return DomSnapshot{
		...dom
		title: title
	}
}

pub fn (dom DomSnapshot) find(selector string) ?DomNode {
	clean := selector.trim_space()
	if clean == '' {
		return none
	}
	for node in dom.nodes {
		if selector_matches(node, clean) {
			return node
		}
	}
	return none
}

// find_all returns every node matching `selector`, in document order.
pub fn (dom DomSnapshot) find_all(selector string) []DomNode {
	clean := selector.trim_space()
	if clean == '' {
		return []
	}
	return dom.nodes.filter(selector_matches(it, clean))
}

// find_by_name returns every node whose `name` attribute equals `name`
// (document order) — backs document.getElementsByName for form controls.
pub fn (dom DomSnapshot) find_by_name(name string) []DomNode {
	if name == '' {
		return []
	}
	return dom.nodes.filter((it.attrs['name'] or { '' }) == name)
}

pub fn selector_matches(node DomNode, selector string) bool {
	if selector.starts_with('#') {
		return node.id == selector[1..]
	}
	if selector.starts_with('.') {
		return selector[1..] in node.classes
	}
	return node.tag == selector.to_lower()
}
