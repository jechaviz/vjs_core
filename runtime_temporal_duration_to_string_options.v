module vjs_core

import math

const temporal_duration_precision_auto = -1

struct TemporalDurationStringOptions {
	precision     int
	increment     i64
	rounding_mode string
}

fn (mut runtime Runtime) temporal_duration_to_string_options(args []Value) !TemporalDurationStringOptions {
	options := if args.len > 0 { args[0] } else { undefined_value() }
	if options.kind != .undefined && !is_ecmascript_object_value(options) {
		runtime.throw_type_error('Temporal.Duration.prototype.toString options must be an object')
		return TemporalDurationStringOptions{}
	}
	if options.kind == .undefined {
		return temporal_duration_string_options_from_precision(temporal_duration_precision_auto,
			'', 'trunc')
	}
	fractional_digits := runtime.temporal_duration_fractional_second_digits_option(options)!
	if runtime.throwing {
		return TemporalDurationStringOptions{}
	}
	rounding_mode := runtime.temporal_duration_rounding_mode_option(options)!
	if runtime.throwing {
		return TemporalDurationStringOptions{}
	}
	smallest_unit := runtime.temporal_duration_smallest_unit_option(options)!
	if runtime.throwing {
		return TemporalDurationStringOptions{}
	}
	return temporal_duration_string_options_from_precision(fractional_digits, smallest_unit,
		rounding_mode)
}

fn temporal_duration_string_options_from_precision(fractional_digits int, smallest_unit string, rounding_mode string) TemporalDurationStringOptions {
	if smallest_unit != '' {
		return match smallest_unit {
			'second' {
				TemporalDurationStringOptions{
					precision:     0
					increment:     temporal_duration_ns_per_second
					rounding_mode: rounding_mode
				}
			}
			'millisecond' {
				TemporalDurationStringOptions{
					precision:     3
					increment:     1000000
					rounding_mode: rounding_mode
				}
			}
			'microsecond' {
				TemporalDurationStringOptions{
					precision:     6
					increment:     1000
					rounding_mode: rounding_mode
				}
			}
			else {
				TemporalDurationStringOptions{
					precision:     9
					increment:     1
					rounding_mode: rounding_mode
				}
			}
		}
	}
	if fractional_digits == temporal_duration_precision_auto {
		return TemporalDurationStringOptions{
			precision:     temporal_duration_precision_auto
			increment:     1
			rounding_mode: rounding_mode
		}
	}
	return TemporalDurationStringOptions{
		precision:     fractional_digits
		increment:     temporal_duration_increment_for_digits(fractional_digits)
		rounding_mode: rounding_mode
	}
}

fn temporal_duration_increment_for_digits(digits int) i64 {
	mut increment := i64(1)
	for step := 0; step < 9 - digits; step++ {
		increment *= 10
	}
	return increment
}

fn (mut runtime Runtime) temporal_duration_fractional_second_digits_option(options Value) !int {
	value := runtime.object_get_property_value(options, 'fractionalSecondDigits')!
	if runtime.throwing || value.kind == .undefined {
		return temporal_duration_precision_auto
	}
	if value.kind == .number {
		if !is_finite_number(value.number) {
			runtime.throw_js_error('RangeError',
				'Temporal.Duration fractionalSecondDigits is out of range')
			return temporal_duration_precision_auto
		}
		digits := int(math.floor(value.number))
		if digits < 0 || digits > 9 {
			runtime.throw_js_error('RangeError',
				'Temporal.Duration fractionalSecondDigits is out of range')
			return temporal_duration_precision_auto
		}
		return digits
	}
	text := runtime.to_js_string_value(value)!
	if runtime.throwing {
		return temporal_duration_precision_auto
	}
	if text != 'auto' {
		runtime.throw_js_error('RangeError', 'Temporal.Duration fractionalSecondDigits is invalid')
		return temporal_duration_precision_auto
	}
	return temporal_duration_precision_auto
}

fn (mut runtime Runtime) temporal_duration_rounding_mode_option(options Value) !string {
	return runtime.temporal_duration_rounding_mode_option_default(options, 'trunc')
}

fn (mut runtime Runtime) temporal_duration_rounding_mode_option_default(options Value, default_mode string) !string {
	value := runtime.object_get_property_value(options, 'roundingMode')!
	if runtime.throwing || value.kind == .undefined {
		return default_mode
	}
	text := runtime.to_js_string_value(value)!
	if runtime.throwing {
		return ''
	}
	if text !in temporal_duration_rounding_modes {
		runtime.throw_js_error('RangeError', 'Temporal.Duration roundingMode is invalid')
		return ''
	}
	return text
}

fn (mut runtime Runtime) temporal_duration_smallest_unit_option(options Value) !string {
	value := runtime.object_get_property_value(options, 'smallestUnit')!
	if runtime.throwing || value.kind == .undefined {
		return ''
	}
	text := runtime.to_js_string_value(value)!
	if runtime.throwing {
		return ''
	}
	unit := temporal_duration_to_string_unit(text)
	if unit == '' {
		runtime.throw_js_error('RangeError', 'Temporal.Duration smallestUnit is invalid')
		return ''
	}
	return unit
}

const temporal_duration_rounding_modes = [
	'ceil',
	'floor',
	'expand',
	'trunc',
	'halfCeil',
	'halfFloor',
	'halfExpand',
	'halfTrunc',
	'halfEven',
]

fn temporal_duration_to_string_unit(text string) string {
	return match text {
		'second', 'seconds' { 'second' }
		'millisecond', 'milliseconds' { 'millisecond' }
		'microsecond', 'microseconds' { 'microsecond' }
		'nanosecond', 'nanoseconds' { 'nanosecond' }
		else { '' }
	}
}
