module vjs_core

pub struct DomNode {
pub:
	id      string
	tag     string
	text    string
	classes []string
	attrs   map[string]string
	// Structural links for tree traversal (children/firstElementChild/
	// nextElementSibling/parentElement). A host that records the DOM tree fills
	// these with document-order indices into DomSnapshot.nodes; parent_index is
	// -1 for a root. When a snapshot is flat (no structure recorded) these stay
	// empty and the traversal accessors report no relatives rather than guessing.
	parent_index  int = -1
	child_indices []int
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
	insert_before
	replace_child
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

// find_index returns the document-order index of the first node matching
// `selector`, or -1 when none matches (or the selector is empty).
pub fn (dom DomSnapshot) find_index(selector string) int {
	clean := selector.trim_space()
	if clean == '' {
		return -1
	}
	for index, node in dom.nodes {
		if selector_matches(node, clean) {
			return index
		}
	}
	return -1
}

// element_children returns the child nodes of the node at `index`, in document
// order, using the recorded child_indices. Empty when the node has no recorded
// structure. Out-of-range child indices are skipped defensively.
pub fn (dom DomSnapshot) element_children(index int) []DomNode {
	if index < 0 || index >= dom.nodes.len {
		return []
	}
	mut out := []DomNode{cap: dom.nodes[index].child_indices.len}
	for child in dom.nodes[index].child_indices {
		if child >= 0 && child < dom.nodes.len {
			out << dom.nodes[child]
		}
	}
	return out
}

// first_element_child returns the index of the node's first recorded child, or
// -1 when it has none.
pub fn (dom DomSnapshot) first_element_child(index int) int {
	if index < 0 || index >= dom.nodes.len {
		return -1
	}
	for child in dom.nodes[index].child_indices {
		if child >= 0 && child < dom.nodes.len {
			return child
		}
	}
	return -1
}

// last_element_child returns the index of the node's last recorded child, or
// -1 when it has none.
pub fn (dom DomSnapshot) last_element_child(index int) int {
	if index < 0 || index >= dom.nodes.len {
		return -1
	}
	kids := dom.nodes[index].child_indices
	for i := kids.len - 1; i >= 0; i-- {
		if kids[i] >= 0 && kids[i] < dom.nodes.len {
			return kids[i]
		}
	}
	return -1
}

// next_element_sibling returns the index of the node that follows `index` among
// its parent's recorded children, or -1 when it is the last child or has no
// recorded parent.
pub fn (dom DomSnapshot) next_element_sibling(index int) int {
	return dom.sibling(index, 1)
}

// previous_element_sibling mirrors next_element_sibling in the other direction.
pub fn (dom DomSnapshot) previous_element_sibling(index int) int {
	return dom.sibling(index, -1)
}

fn (dom DomSnapshot) sibling(index int, step int) int {
	if index < 0 || index >= dom.nodes.len {
		return -1
	}
	parent := dom.nodes[index].parent_index
	if parent < 0 || parent >= dom.nodes.len {
		return -1
	}
	kids := dom.nodes[parent].child_indices
	for i, child in kids {
		if child == index {
			target := i + step
			if target >= 0 && target < kids.len {
				sib := kids[target]
				if sib >= 0 && sib < dom.nodes.len {
					return sib
				}
			}
			return -1
		}
	}
	return -1
}

// node_selector returns a stable selector addressing the node at `index`,
// preferring its id (#id) so later reads/mutations retarget the same element.
// Falls back to its tag when the node has no id.
pub fn (dom DomSnapshot) node_selector(index int) string {
	if index < 0 || index >= dom.nodes.len {
		return ''
	}
	node := dom.nodes[index]
	if node.id != '' {
		return '#' + node.id
	}
	return node.tag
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
