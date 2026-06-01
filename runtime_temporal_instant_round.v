module veloscript_core

import math

struct TemporalInstantRoundOptions {
	smallest_unit      string
	rounding_increment i64
	rounding_mode      string
}

fn (mut runtime Runtime) temporal_instant_round_value(epoch Value, args []Value) !Value {
	options := runtime.temporal_instant_round_options(args)!
	if runtime.throwing {
		return undefined_value()
	}
	quantum := temporal_instant_round_quantum(options.smallest_unit, options.rounding_increment)
	if quantum == '' {
		return runtime.throw_js_error('RangeError',
			'Temporal.Instant.prototype.round roundingIncrement is invalid')
	}
	rounded := temporal_instant_round_epoch(epoch.text, quantum, options.rounding_mode)
	return runtime.temporal_instant_object_from_epoch_text(rounded)
}

fn (mut runtime Runtime) temporal_instant_round_options(args []Value) !TemporalInstantRoundOptions {
	value := if args.len > 0 { args[0] } else { undefined_value() }
	if value.kind == .str {
		unit := runtime.temporal_instant_round_unit(value)!
		if runtime.throwing {
			return TemporalInstantRoundOptions{}
		}
		return TemporalInstantRoundOptions{
			smallest_unit:      unit
			rounding_increment: 1
			rounding_mode:      'halfExpand'
		}
	}
	if !is_ecmascript_object_value(value) {
		runtime.throw_type_error('Temporal.Instant.prototype.round options must be an object or string')
		return TemporalInstantRoundOptions{}
	}
	increment := runtime.temporal_instant_rounding_increment_option(value)!
	if runtime.throwing {
		return TemporalInstantRoundOptions{}
	}
	rounding_mode := runtime.temporal_duration_rounding_mode_option_default(value, 'halfExpand')!
	if runtime.throwing {
		return TemporalInstantRoundOptions{}
	}
	unit_value := runtime.object_get_property_value(value, 'smallestUnit')!
	if runtime.throwing {
		return TemporalInstantRoundOptions{}
	}
	if unit_value.kind == .undefined {
		runtime.throw_js_error('RangeError',
			'Temporal.Instant.prototype.round smallestUnit is required')
		return TemporalInstantRoundOptions{}
	}
	unit := runtime.temporal_instant_round_unit(unit_value)!
	if runtime.throwing {
		return TemporalInstantRoundOptions{}
	}
	return TemporalInstantRoundOptions{
		smallest_unit:      unit
		rounding_increment: increment
		rounding_mode:      rounding_mode
	}
}

fn (mut runtime Runtime) temporal_instant_rounding_increment_option(options Value) !i64 {
	value := runtime.object_get_property_value(options, 'roundingIncrement')!
	if runtime.throwing || value.kind == .undefined {
		return 1
	}
	number := runtime.to_number_value(value)!
	if runtime.throwing {
		return 1
	}
	if is_nan_number(number) || !is_finite_number(number) {
		runtime.throw_js_error('RangeError',
			'Temporal.Instant.prototype.round roundingIncrement is out of range')
		return 1
	}
	increment := math.trunc(number)
	if increment < 1 || increment > 1000000000 {
		runtime.throw_js_error('RangeError',
			'Temporal.Instant.prototype.round roundingIncrement is out of range')
		return 1
	}
	return i64(increment)
}

fn (mut runtime Runtime) temporal_instant_round_unit(value Value) !string {
	text := runtime.to_js_string_value(value)!
	if runtime.throwing {
		return ''
	}
	unit := temporal_duration_normalize_total_unit(text)
	if unit !in ['hour', 'minute', 'second', 'millisecond', 'microsecond', 'nanosecond'] {
		runtime.throw_js_error('RangeError',
			'Temporal.Instant.prototype.round smallestUnit is invalid')
		return ''
	}
	return unit
}

fn temporal_instant_round_quantum(unit string, increment i64) string {
	if increment < 1 {
		return ''
	}
	unit_nanoseconds := temporal_duration_round_unit_nanoseconds_text(unit)
	quantum := bigint_decimal_mul_text(unit_nanoseconds, increment.str())
	_, remainder := bigint_decimal_div_mod_text(temporal_duration_ns_per_day_text, quantum) or {
		return ''
	}
	if remainder != '0' {
		return ''
	}
	return quantum
}

fn temporal_instant_round_epoch(epoch string, quantum string, rounding_mode string) string {
	if temporal_decimal_compare_text(quantum, '1') <= 0 {
		return epoch
	}
	parts := bigint_decimal_parts(epoch)
	quotient, remainder := bigint_decimal_div_mod_text(parts.digits, quantum) or { return epoch }
	if remainder == '0' {
		return epoch
	}
	if parts.negative {
		return temporal_instant_round_negative_epoch(quotient, remainder, quantum, rounding_mode)
	}
	return temporal_instant_round_positive_epoch(quotient, remainder, quantum, rounding_mode)
}

fn temporal_instant_round_positive_epoch(quotient string, remainder string, quantum string, rounding_mode string) string {
	lower := bigint_decimal_mul_text(quotient, quantum)
	upper := bigint_decimal_add_text(lower, quantum)
	distance_upper := bigint_decimal_sub_text(quantum, remainder)
	return temporal_instant_choose_rounding_boundary(lower, upper, remainder, distance_upper,
		quantum, rounding_mode)
}

fn temporal_instant_round_negative_epoch(quotient string, remainder string, quantum string, rounding_mode string) string {
	upper_abs := bigint_decimal_mul_text(quotient, quantum)
	lower_abs := bigint_decimal_add_text(upper_abs, quantum)
	lower := bigint_decimal_sub_text('0', lower_abs)
	upper := bigint_decimal_sub_text('0', upper_abs)
	distance_lower := bigint_decimal_sub_text(quantum, remainder)
	return temporal_instant_choose_rounding_boundary(lower, upper, distance_lower, remainder,
		quantum, rounding_mode)
}

fn temporal_instant_choose_rounding_boundary(lower string, upper string, distance_lower string, distance_upper string, quantum string, rounding_mode string) string {
	return match rounding_mode {
		'floor', 'trunc' {
			lower
		}
		'ceil', 'expand' {
			upper
		}
		'halfCeil', 'halfFloor', 'halfExpand', 'halfTrunc', 'halfEven' {
			temporal_instant_choose_half_rounding_boundary(lower, upper, distance_lower,
				distance_upper, quantum, rounding_mode)
		}
		else {
			lower
		}
	}
}

fn temporal_instant_choose_half_rounding_boundary(lower string, upper string, distance_lower string, distance_upper string, quantum string, rounding_mode string) string {
	comparison := temporal_decimal_compare_text(distance_lower, distance_upper)
	if comparison < 0 {
		return lower
	}
	if comparison > 0 {
		return upper
	}
	return match rounding_mode {
		'halfFloor', 'halfTrunc' {
			lower
		}
		'halfEven' {
			if temporal_instant_round_boundary_is_odd(lower, quantum) {
				upper
			} else {
				lower
			}
		}
		else {
			upper
		}
	}
}

fn temporal_instant_round_boundary_is_odd(boundary string, quantum string) bool {
	parts := bigint_decimal_parts(boundary)
	quotient, _ := bigint_decimal_div_mod_text(parts.digits, quantum) or { return false }
	return temporal_decimal_text_is_odd(quotient)
}
