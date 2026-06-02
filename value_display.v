module veloscript_core

import math

pub fn (value Value) display() string {
	return match value.kind {
		.undefined {
			'undefined'
		}
		.null {
			'null'
		}
		.boolean {
			if value.boolean {
				'true'
			} else {
				'false'
			}
		}
		.number {
			if value.text != '' {
				value.text
			} else {
				trim_number(value.number)
			}
		}
		.bigint {
			value.text
		}
		.str {
			value.text
		}
		.symbol {
			'Symbol(${value.text})'
		}
		.regexp {
			'/${value.text}/${value.flags}'
		}
		.date {
			'[object Date]'
		}
		.object {
			message := value.fields['message'] or { undefined_value() }
			if value.text != '' && message.kind == .str {
				'${value.text}: ${message.text}'
			} else if value.text == 'WeakRef' || value.text == 'FinalizationRegistry' {
				'[object ${value.text}]'
			} else {
				'[object Object]'
			}
		}
		.array {
			value.items.map(it.display()).join(',')
		}
		.set {
			if value.text == 'WeakSet' {
				'[object WeakSet]'
			} else {
				'[object Set]'
			}
		}
		.map {
			if value.text == 'WeakMap' {
				'[object WeakMap]'
			} else {
				'[object Map]'
			}
		}
		.promise {
			'[object Promise]'
		}
		.proxy {
			'[object Object]'
		}
		.func {
			'[function]'
		}
		.native_func {
			'[function]'
		}
		.dom_node {
			'[dom ${value.selector}]'
		}
		.class_list {
			'[classList ${value.selector}]'
		}
	}
}

fn trim_number(value f64) string {
	if value != value {
		return 'NaN'
	}
	if value == math.inf(1) {
		return 'Infinity'
	}
	if value == math.inf(-1) {
		return '-Infinity'
	}
	if value >= -9007199254740991.0 && value <= 9007199254740991.0 && value == f64(i64(value)) {
		return i64(value).str()
	}
	text := value.str()
	if text.ends_with('.0') {
		return text[..text.len - 2]
	}
	return text
}
