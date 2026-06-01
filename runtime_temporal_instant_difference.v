module veloscript_core

struct TemporalInstantDifferenceOptions {
	largest_unit       string
	smallest_unit      string
	rounding_increment i64
	rounding_mode      string
}

fn (mut runtime Runtime) temporal_instant_difference_value(epoch Value, args []Value, operation string) !Value {
	other := if args.len > 0 { args[0] } else { undefined_value() }
	other_epoch := runtime.temporal_instant_epoch_nanoseconds_from_value(other)!
	if runtime.throwing {
		return undefined_value()
	}
	options_value := if args.len > 1 { args[1] } else { undefined_value() }
	options := runtime.temporal_instant_difference_options(options_value)!
	if runtime.throwing {
		return undefined_value()
	}
	delta := if operation == 'since' {
		bigint_decimal_sub_text(epoch.text, other_epoch)
	} else {
		bigint_decimal_sub_text(other_epoch, epoch.text)
	}
	total := temporal_instant_difference_round_total(temporal_instant_signed_total(delta), options)
	parts := temporal_duration_parts_from_signed_total(total, options.largest_unit)
	return runtime.temporal_duration_object(parts, runtime.current_temporal_duration_prototype())
}

fn (mut runtime Runtime) temporal_instant_difference_options(value Value) !TemporalInstantDifferenceOptions {
	if value.kind == .undefined {
		return temporal_instant_difference_default_options('nanosecond')
	}
	if !is_ecmascript_object_value(value) {
		runtime.throw_type_error('Temporal.Instant.prototype difference options must be an object')
		return TemporalInstantDifferenceOptions{}
	}
	largest_value := runtime.object_get_property_value(value, 'largestUnit')!
	if runtime.throwing {
		return TemporalInstantDifferenceOptions{}
	}
	largest_unit := runtime.temporal_instant_difference_unit_value(largest_value)!
	if runtime.throwing {
		return TemporalInstantDifferenceOptions{}
	}
	increment := runtime.temporal_instant_rounding_increment_option(value)!
	if runtime.throwing {
		return TemporalInstantDifferenceOptions{}
	}
	rounding_mode := runtime.temporal_duration_rounding_mode_option_default(value, 'trunc')!
	if runtime.throwing {
		return TemporalInstantDifferenceOptions{}
	}
	smallest_value := runtime.object_get_property_value(value, 'smallestUnit')!
	if runtime.throwing {
		return TemporalInstantDifferenceOptions{}
	}
	smallest_unit := runtime.temporal_instant_difference_unit_value(smallest_value)!
	if runtime.throwing {
		return TemporalInstantDifferenceOptions{}
	}
	return runtime.temporal_instant_difference_validated_options(largest_unit, smallest_unit,
		increment, rounding_mode)!
}

fn temporal_instant_difference_default_options(smallest_unit string) TemporalInstantDifferenceOptions {
	return TemporalInstantDifferenceOptions{
		largest_unit:       temporal_instant_difference_default_largest_unit(smallest_unit)
		smallest_unit:      smallest_unit
		rounding_increment: 1
		rounding_mode:      'trunc'
	}
}

fn (mut runtime Runtime) temporal_instant_difference_unit_value(value Value) !string {
	if value.kind == .undefined {
		return ''
	}
	text := runtime.to_js_string_value(value)!
	if runtime.throwing {
		return ''
	}
	unit := temporal_duration_normalize_total_unit(text)
	if unit == '' {
		return '#invalid'
	}
	return unit
}

fn (mut runtime Runtime) temporal_instant_difference_validated_options(largest_unit string, smallest_unit string, increment i64, rounding_mode string) !TemporalInstantDifferenceOptions {
	smallest := if smallest_unit == '' { 'nanosecond' } else { smallest_unit }
	largest := if largest_unit == '' {
		temporal_instant_difference_default_largest_unit(smallest)
	} else {
		largest_unit
	}
	if !temporal_instant_difference_unit_allowed(largest) {
		runtime.throw_js_error('RangeError',
			'Temporal.Instant.prototype difference largestUnit is invalid')
		return TemporalInstantDifferenceOptions{}
	}
	if !temporal_instant_difference_unit_allowed(smallest) {
		runtime.throw_js_error('RangeError',
			'Temporal.Instant.prototype difference smallestUnit is invalid')
		return TemporalInstantDifferenceOptions{}
	}
	if temporal_instant_difference_unit_rank(smallest) < temporal_instant_difference_unit_rank(largest) {
		runtime.throw_js_error('RangeError',
			'Temporal.Instant.prototype difference smallestUnit is larger than largestUnit')
		return TemporalInstantDifferenceOptions{}
	}
	runtime.temporal_duration_validate_rounding_increment(smallest, increment)!
	if runtime.throwing {
		return TemporalInstantDifferenceOptions{}
	}
	return TemporalInstantDifferenceOptions{
		largest_unit:       largest
		smallest_unit:      smallest
		rounding_increment: increment
		rounding_mode:      rounding_mode
	}
}

fn temporal_instant_difference_unit_allowed(unit string) bool {
	return unit in ['hour', 'minute', 'second', 'millisecond', 'microsecond', 'nanosecond']
}

fn temporal_instant_difference_default_largest_unit(smallest_unit string) string {
	return match smallest_unit {
		'hour' { 'hour' }
		'minute' { 'minute' }
		else { 'second' }
	}
}

fn temporal_instant_difference_unit_rank(unit string) int {
	return match unit {
		'hour' { 0 }
		'minute' { 1 }
		'second' { 2 }
		'millisecond' { 3 }
		'microsecond' { 4 }
		else { 5 }
	}
}

fn temporal_instant_signed_total(delta string) TemporalSignedDecimal {
	parts := bigint_decimal_parts(delta)
	if parts.digits == '0' {
		return TemporalSignedDecimal{}
	}
	return TemporalSignedDecimal{
		sign:   if parts.negative { -1 } else { 1 }
		digits: parts.digits
	}
}

fn temporal_instant_difference_round_total(total TemporalSignedDecimal, options TemporalInstantDifferenceOptions) TemporalSignedDecimal {
	if total.sign == 0 || total.digits == '0' {
		return total
	}
	unit_nanoseconds := temporal_duration_round_unit_nanoseconds_text(options.smallest_unit)
	quantum := bigint_decimal_mul_text(unit_nanoseconds, options.rounding_increment.str())
	rounded := temporal_duration_round_total_nanoseconds_decimal(total.digits, quantum,
		options.rounding_mode, total.sign)
	if rounded == '0' {
		return TemporalSignedDecimal{}
	}
	return TemporalSignedDecimal{
		sign:   total.sign
		digits: rounded
	}
}
