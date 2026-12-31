module vjs_core

fn test_runtime_emits_title_operation() {
	result := run('document.title = "Demo";', empty_dom(), strict_policy())
	assert result.ok
	assert result.ops.len == 1
	assert result.ops[0].kind == .set_title
	assert result.ops[0].value == 'Demo'
}

fn test_runtime_query_selector_text_content() {
	dom := DomSnapshot{
		nodes: [
			DomNode{
				id:   'msg'
				tag:  'p'
				text: 'old'
			},
		]
	}
	result := run('let el = document.querySelector("#msg"); el.textContent = "Hola";', dom,
		strict_policy())
	assert result.ok
	assert result.ops.len == 1
	assert result.ops[0].kind == .set_text
	assert result.ops[0].selector == '#msg'
	assert result.ops[0].value == 'Hola'
}

fn test_runtime_class_list_event_and_timer_are_operations() {
	dom := DomSnapshot{
		nodes: [
			DomNode{
				id:      'btn'
				tag:     'button'
				classes: ['action']
			},
		]
	}
	source := 'let el = document.querySelector(".action"); el.classList.add("on"); el.addEventListener("click", function () { el.textContent = "clicked"; }); setTimeout(function () { document.title = "late"; }, 10);'
	result := run(source, dom, strict_policy())
	assert result.ok
	assert result.ops.len == 4
	assert result.ops[0].kind == .add_class
	assert result.ops[1].kind == .add_event
	assert result.ops[2].kind == .timer
	assert result.ops[2].delay_ms == 10
	// pending timers run at the end of the script, so what they do shows up too
	assert result.ops[3].kind == .set_title
}

fn test_runtime_set_attribute_emits_operation() {
	dom := DomSnapshot{
		nodes: [
			DomNode{
				id:  'box'
				tag: 'div'
			},
		]
	}
	result := run('let el = document.getElementById("box"); el.setAttribute("data-state", "open");',
		dom, strict_policy())
	assert result.ok
	assert result.ops.len == 1
	assert result.ops[0].kind == .set_attr
	assert result.ops[0].selector == '#box'
	assert result.ops[0].name == 'data-state'
	assert result.ops[0].value == 'open'
}

fn test_runtime_get_attribute_reads_dom_snapshot() {
	dom := DomSnapshot{
		nodes: [
			DomNode{
				id:    'link'
				tag:   'a'
				attrs: {
					'href': '/next'
				}
			},
		]
	}
	result := run('let el = document.getElementById("link"); el.setAttribute("title", el.getAttribute("href"));',
		dom, strict_policy())
	assert result.ok
	assert result.ops.len == 1
	assert result.ops[0].kind == .set_attr
	assert result.ops[0].name == 'title'
	assert result.ops[0].value == '/next'
}

fn test_runtime_class_name_assignment_emits_set_attr() {
	dom := DomSnapshot{
		nodes: [
			DomNode{
				id:      'box'
				tag:     'div'
				classes: ['old']
			},
		]
	}
	result := run('let el = document.getElementById("box"); el.className = "alpha beta";',
		dom, strict_policy())
	assert result.ok
	assert result.ops.len == 1
	assert result.ops[0].kind == .set_attr
	assert result.ops[0].selector == '#box'
	assert result.ops[0].name == 'class'
	assert result.ops[0].value == 'alpha beta'
}

fn test_runtime_class_name_and_tag_name_read_from_snapshot() {
	dom := DomSnapshot{
		nodes: [
			DomNode{
				id:      'box'
				tag:     'section'
				classes: ['card', 'wide']
			},
		]
	}
	result := run('let el = document.getElementById("box"); document.title = el.className + "|" + el.tagName + "|" + el.id;',
		dom, strict_policy())
	assert result.ok
	assert result.ops.len == 1
	assert result.ops[0].kind == .set_title
	assert result.ops[0].value == 'card wide|SECTION|box'
}

fn test_runtime_input_value_round_trip() {
	dom := DomSnapshot{
		nodes: [
			DomNode{
				id:    'q'
				tag:   'input'
				attrs: {
					'value': 'hello'
				}
			},
		]
	}
	// Read the current value, then write a derived value back.
	result := run('let el = document.getElementById("q"); el.value = el.value + " world";',
		dom, strict_policy())
	assert result.ok
	assert result.ops.len == 1
	assert result.ops[0].kind == .set_attr
	assert result.ops[0].selector == '#q'
	assert result.ops[0].name == 'value'
	assert result.ops[0].value == 'hello world'
}

fn test_runtime_query_selector_all_returns_matching_elements() {
	dom := DomSnapshot{
		nodes: [
			DomNode{
				id:      'a'
				tag:     'li'
				classes: ['item']
			},
			DomNode{
				id:      'b'
				tag:     'li'
				classes: ['item']
			},
			DomNode{
				id:  'c'
				tag: 'p'
			},
		]
	}
	source := 'let els = document.querySelectorAll(".item");
		document.title = els.length + ":" + els[0].id + "," + els[1].id;'
	result := run(source, dom, strict_policy())
	assert result.ok
	assert result.ops.len == 1
	assert result.ops[0].kind == .set_title
	assert result.ops[0].value == '2:a,b'
}

fn test_runtime_query_selector_all_empty_when_no_match() {
	result := run('let els = document.querySelectorAll(".none"); document.title = els.length.toString();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.ops.len == 1
	assert result.ops[0].value == '0'
}

fn test_runtime_get_elements_by_name() {
	dom := DomSnapshot{
		nodes: [
			DomNode{
				id:    'e'
				tag:   'input'
				attrs: {
					'name':  'email'
					'value': 'a@b.c'
				}
			},
			DomNode{
				tag:   'input'
				attrs: {
					'name': 'other'
				}
			},
		]
	}
	source := 'let f = document.getElementsByName("email");
		document.title = f.length + ":" + f[0].value;'
	result := run(source, dom, strict_policy())
	assert result.ok
	assert result.ops.len == 1
	assert result.ops[0].value == '1:a@b.c'
}

fn test_runtime_get_elements_by_class_and_tag() {
	dom := DomSnapshot{
		nodes: [
			DomNode{
				id:      'a'
				tag:     'li'
				classes: ['item']
			},
			DomNode{
				id:      'b'
				tag:     'li'
				classes: ['item']
			},
			DomNode{
				id:  'c'
				tag: 'p'
			},
		]
	}
	source := 'let byClass = document.getElementsByClassName("item");
		let byTag = document.getElementsByTagName("li");
		document.title = byClass.length + "/" + byTag.length + ":" + byTag[1].id;'
	result := run(source, dom, strict_policy())
	assert result.ok
	assert result.ops.len == 1
	assert result.ops[0].value == '2/2:b'
}

fn test_runtime_style_property_emits_set_style() {
	dom := DomSnapshot{
		nodes: [
			DomNode{
				id:  'box'
				tag: 'div'
			},
		]
	}
	source := 'let el = document.getElementById("box");
		el.style.background = "#1a73e8";
		el.style.backgroundColor = "red";'
	result := run(source, dom, strict_policy())
	assert result.ok
	assert result.ops.len == 2
	assert result.ops[0].kind == .set_style
	assert result.ops[0].selector == '#box'
	assert result.ops[0].name == 'background'
	assert result.ops[0].value == '#1a73e8'
	assert result.ops[1].kind == .set_style
	assert result.ops[1].name == 'background-color'
	assert result.ops[1].value == 'red'
}

fn test_runtime_style_property_read_from_snapshot() {
	dom := DomSnapshot{
		nodes: [
			DomNode{
				id:    'box'
				tag:   'div'
				attrs: {
					'style': 'background-color: red; color: #fff'
				}
			},
		]
	}
	source := 'let el = document.getElementById("box");
		document.title = el.style.backgroundColor + "|" + el.style.color + "|" + el.style.margin;'
	result := run(source, dom, strict_policy())
	assert result.ok
	assert result.ops.len == 1
	assert result.ops[0].kind == .set_title
	// backgroundColor reads the kebab declaration; margin is absent -> ''
	assert result.ops[0].value == 'red|#fff|'
}

fn test_runtime_document_body_accessor_and_chained_mutation() {
	dom := DomSnapshot{
		nodes: [
			DomNode{
				tag: 'html'
			},
			DomNode{
				tag: 'body'
			},
		]
	}
	source := 'document.body.style.background = "#101820";
		document.body.className = "ready";
		document.title = document.documentElement.tagName;'
	result := run(source, dom, strict_policy())
	assert result.ok
	assert result.ops.len == 3
	assert result.ops[0].kind == .set_style
	assert result.ops[0].selector == 'body'
	assert result.ops[0].name == 'background'
	assert result.ops[1].kind == .set_attr
	assert result.ops[1].selector == 'body'
	assert result.ops[1].name == 'class'
	assert result.ops[2].kind == .set_title
	assert result.ops[2].value == 'HTML'
}

fn test_runtime_create_and_append_child_emits_html() {
	dom := DomSnapshot{
		nodes: [
			DomNode{
				id:  'list'
				tag: 'ul'
			},
		]
	}
	source := 'let li = document.createElement("li");
		li.textContent = "Item";
		li.className = "row";
		li.id = "first";
		document.getElementById("list").appendChild(li);'
	result := run(source, dom, strict_policy())
	assert result.ok
	assert result.ops.len == 1
	assert result.ops[0].kind == .append_child
	assert result.ops[0].selector == '#list'
	assert result.ops[0].value == '<li id="first" class="row">Item</li>'
}

fn test_runtime_nested_created_element_appends() {
	dom := DomSnapshot{
		nodes: [
			DomNode{
				id:  'host'
				tag: 'div'
			},
		]
	}
	source := 'let ul = document.createElement("ul");
		let a = document.createElement("li");
		a.textContent = "one";
		let b = document.createElement("li");
		b.textContent = "two";
		ul.appendChild(a);
		ul.appendChild(b);
		document.getElementById("host").appendChild(ul);'
	result := run(source, dom, strict_policy())
	assert result.ok
	assert result.ops.len == 1
	assert result.ops[0].kind == .append_child
	assert result.ops[0].selector == '#host'
	assert result.ops[0].value == '<ul><li>one</li><li>two</li></ul>'
}

fn test_runtime_created_element_serializes_set_attribute() {
	dom := DomSnapshot{
		nodes: [
			DomNode{
				id:  'host'
				tag: 'div'
			},
		]
	}
	source := 'let a = document.createElement("a");
		a.textContent = "link";
		a.setAttribute("href", "/next");
		a.setAttribute("data-role", "cta");
		document.getElementById("host").appendChild(a);'
	result := run(source, dom, strict_policy())
	assert result.ok
	assert result.ops.len == 1
	html := result.ops[0].value
	assert html.contains('href="/next"')
	assert html.contains('data-role="cta"')
	assert html.contains('>link</a>')
}

fn test_runtime_created_element_serializes_style() {
	dom := DomSnapshot{
		nodes: [
			DomNode{
				id:  'host'
				tag: 'div'
			},
		]
	}
	source := 'let d = document.createElement("div");
		d.textContent = "Box";
		d.style.background = "#1a73e8";
		d.style.color = "#ffffff";
		document.getElementById("host").appendChild(d);'
	result := run(source, dom, strict_policy())
	assert result.ok
	assert result.ops.len == 1
	assert result.ops[0].kind == .append_child
	html := result.ops[0].value
	assert html.starts_with('<div')
	assert html.contains('background: #1a73e8')
	assert html.contains('color: #ffffff')
	assert html.contains('>Box</div>')
}

fn test_runtime_inner_html_assignment_emits_operation() {
	dom := DomSnapshot{
		nodes: [
			DomNode{
				id:   'box'
				tag:  'div'
				text: 'old'
			},
		]
	}
	result := run('let el = document.getElementById("box"); el.innerHTML = "<b>hi</b>";',
		dom, strict_policy())
	assert result.ok
	assert result.ops.len == 1
	assert result.ops[0].kind == .set_inner_html
	assert result.ops[0].selector == '#box'
	assert result.ops[0].value == '<b>hi</b>'
}

fn test_runtime_remove_attribute_emits_operation() {
	dom := DomSnapshot{
		nodes: [
			DomNode{
				id:    'box'
				tag:   'div'
				attrs: {
					'hidden': 'true'
				}
			},
		]
	}
	result := run('let el = document.getElementById("box"); el.removeAttribute("hidden");',
		dom, strict_policy())
	assert result.ok
	assert result.ops.len == 1
	assert result.ops[0].kind == .remove_attr
	assert result.ops[0].selector == '#box'
	assert result.ops[0].name == 'hidden'
}

fn test_runtime_has_attribute_and_matches_read_snapshot() {
	dom := DomSnapshot{
		nodes: [
			DomNode{
				id:      'cta'
				tag:     'a'
				classes: ['btn', 'primary']
				attrs:   {
					'href': '/go'
				}
			},
		]
	}
	source := 'let el = document.getElementById("cta");
		let parts = [];
		parts.push(el.hasAttribute("href") ? "1" : "0");
		parts.push(el.hasAttribute("target") ? "1" : "0");
		parts.push(el.matches(".primary") ? "1" : "0");
		parts.push(el.matches(".missing") ? "1" : "0");
		document.title = parts.join("");'
	result := run(source, dom, strict_policy())
	assert result.ok
	assert result.ops.len == 1
	assert result.ops[0].kind == .set_title
	assert result.ops[0].value == '1010'
}

fn test_runtime_full_dom_automation_scenario() {
	// Integration contract: a realistic AI-automation flow composes query, read,
	// text/class/attr/style mutations and node creation into one ordered op list.
	dom := DomSnapshot{
		nodes: [
			DomNode{
				id:   'title'
				tag:  'h1'
				text: 'Hi'
			},
			DomNode{
				id:  'list'
				tag: 'ul'
			},
		]
	}
	source := 'let t = document.getElementById("title");
		t.textContent = t.textContent + "!";
		t.classList.add("done");
		t.setAttribute("data-seen", "1");
		t.style.color = "#ffffff";
		let item = document.createElement("li");
		item.textContent = "added";
		document.getElementById("list").appendChild(item);'
	result := run(source, dom, strict_policy())
	assert result.ok
	assert result.ops.len == 5
	assert result.ops[0].kind == .set_text
	assert result.ops[0].selector == '#title'
	assert result.ops[0].value == 'Hi!'
	assert result.ops[1].kind == .add_class
	assert result.ops[1].value == 'done'
	assert result.ops[2].kind == .set_attr
	assert result.ops[2].name == 'data-seen'
	assert result.ops[3].kind == .set_style
	assert result.ops[3].name == 'color'
	assert result.ops[3].value == '#ffffff'
	assert result.ops[4].kind == .append_child
	assert result.ops[4].selector == '#list'
	assert result.ops[4].value == '<li>added</li>'
}

fn test_runtime_policy_blocks_timers() {
	result := run('setTimeout(function () {}, 1);', empty_dom(), tiny_policy())
	assert !result.ok
	assert result.error.contains('timers blocked')
}

fn test_runtime_step_limit_reports_error() {
	result := run('let a = "x"; let b = "y"; let c = a + b;', empty_dom(), RuntimePolicy{
		max_source_bytes: 2048
		max_steps:        2
		max_dom_nodes:    128
	})
	assert !result.ok
	assert result.error.contains('step limit')
}

fn test_runtime_wall_time_limit_reports_error() {
	result := run('while (true) { var x = 1; }', empty_dom(), RuntimePolicy{
		max_source_bytes: 2048
		max_steps:        1000000
		max_runtime_ms:   1
		max_dom_nodes:    128
	})
	assert !result.ok
	assert result.error.contains('time limit')
}

fn test_runtime_uses_numeric_addition_for_numbers() {
	result := run('1 + 2 * 3;', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '7'
}

fn test_runtime_accepts_utf8_identifier_names() {
	result := run('function f(ms, µs) { return µs + ms; } f(2, 3);', empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '5'
}

fn test_runtime_test262_top_level_functions_resolve_active_scope_without_capture() {
	result := run('const value = 42; function read() { return value; } read();', empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
	})
	assert result.ok, result.error
	assert result.value.display() == '42'
}
