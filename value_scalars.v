module veloscript_core

import math

const cached_bigint_minus_one_value = Value{
	kind: .bigint
	text: '-1'
}
const cached_bigint_zero_value = Value{
	kind: .bigint
	text: '0'
}
const cached_bigint_one_value = Value{
	kind: .bigint
	text: '1'
}
const cached_bigint_two_value = Value{
	kind: .bigint
	text: '2'
}
const cached_bigint_thousand_value = Value{
	kind: .bigint
	text: '1000'
}
const cached_undefined_value = Value{
	kind: .undefined
}
const cached_null_value = Value{
	kind: .null
}
const cached_number_minus_one_value = Value{
	kind:   .number
	number: -1.0
}
const cached_number_zero_value = Value{
	kind:   .number
	number: 0.0
}
const cached_number_one_value = Value{
	kind:   .number
	number: 1.0
}
const cached_number_two_value = Value{
	kind:   .number
	number: 2.0
}
const cached_number_three_value = Value{
	kind:   .number
	number: 3.0
}
const cached_number_four_value = Value{
	kind:   .number
	number: 4.0
}
const cached_number_five_value = Value{
	kind:   .number
	number: 5.0
}
const cached_number_six_value = Value{
	kind:   .number
	number: 6.0
}
const cached_number_seven_value = Value{
	kind:   .number
	number: 7.0
}
const cached_number_eight_value = Value{
	kind:   .number
	number: 8.0
}
const cached_number_nine_value = Value{
	kind:   .number
	number: 9.0
}
const cached_number_ten_value = Value{
	kind:   .number
	number: 10.0
}
const cached_false_value = Value{
	kind:    .boolean
	boolean: false
}
const cached_true_value = Value{
	kind:    .boolean
	boolean: true
}

pub fn undefined_value() Value {
	return cached_undefined_value
}

pub fn null_value() Value {
	return cached_null_value
}

pub fn bool_value(value bool) Value {
	if value {
		return cached_true_value
	}
	return cached_false_value
}

pub fn number_value(value f64) Value {
	if value == -1.0 {
		return cached_number_minus_one_value
	}
	if value == 0.0 && math.f64_bits(value) == math.f64_bits(0.0) {
		return cached_number_zero_value
	}
	if value == 1.0 {
		return cached_number_one_value
	}
	if value == 2.0 {
		return cached_number_two_value
	}
	if value == 3.0 {
		return cached_number_three_value
	}
	if value == 4.0 {
		return cached_number_four_value
	}
	if value == 5.0 {
		return cached_number_five_value
	}
	if value == 6.0 {
		return cached_number_six_value
	}
	if value == 7.0 {
		return cached_number_seven_value
	}
	if value == 8.0 {
		return cached_number_eight_value
	}
	if value == 9.0 {
		return cached_number_nine_value
	}
	if value == 10.0 {
		return cached_number_ten_value
	}
	return Value{
		kind:   .number
		number: value
	}
}

pub fn bigint_value(value string) Value {
	match value {
		'-1' { return cached_bigint_minus_one_value }
		'0' { return cached_bigint_zero_value }
		'1' { return cached_bigint_one_value }
		'2' { return cached_bigint_two_value }
		'1000' { return cached_bigint_thousand_value }
		else {}
	}

	return Value{
		kind: .bigint
		text: value
	}
}

pub fn string_value(value string) Value {
	return Value{
		kind: .str
		text: value
	}
}

pub fn symbol_value(value string) Value {
	return Value{
		kind: .symbol
		text: value
	}
}

pub fn regexp_value(pattern string, flags string) Value {
	return Value{
		kind:  .regexp
		text:  pattern
		flags: flags
	}
}

pub fn date_value(ms f64) Value {
	return Value{
		kind:      .date
		number:    ms
		text:      trim_number(ms)
		has_proto: true
		hidden:    {
			object_prototype_storage_key: builtin_date_prototype_reference()
		}
	}
}
