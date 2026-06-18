module vjs_core

import math
import strconv
import strings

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
			message := value.fields['message'] or {
				value.hidden['message'] or { undefined_value() }
			}
			if value.text != '' && message.kind == .str {
				'${value.text}: ${message.text}'
			} else if value.text == 'WeakRef' || value.text == 'FinalizationRegistry' {
				'[object ${value.text}]'
			} else {
				'[object Object]'
			}
		}
		.array {
			array_display_text(value.items)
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
		.dom_style {
			'[style ${value.selector}]'
		}
		.dom_dataset {
			'[dataset ${value.selector}]'
		}
	}
}

fn array_display_text(items []Value) string {
	if items.len == 0 {
		return ''
	}
	mut out := strings.new_builder(runtime_join_builder_capacity(items.len, 1, 0))
	for index, item in items {
		if index > 0 {
			out.write_u8(`,`)
		}
		out.write_string(item.display())
	}
	return out.str()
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
	absolute := math.abs(value)
	if absolute >= 1.0e-6 && absolute < 1.0e21 {
		return trim_number_decimal_text(strconv.f64_to_str_l(value))
	}
	text := value.str()
	if text.ends_with('.0') {
		return text[..text.len - 2]
	}
	return normalize_js_exponent(text)
}

fn trim_number_decimal_text(text string) string {
	if text.ends_with('.0') {
		return text[..text.len - 2]
	}
	return text
}
