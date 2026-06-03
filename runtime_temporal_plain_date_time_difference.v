module veloscript_core

fn (mut runtime Runtime) temporal_plain_date_time_difference_value(receiver Value, args []Value, operation string) !Value {
	value := if args.len > 0 { args[0] } else { undefined_value() }
	base := temporal_plain_date_time_compare_parts_from_object(receiver)
	other := runtime.temporal_plain_date_time_compare_parts_from_value(value)!
	if runtime.throwing {
		return undefined_value()
	}
	runtime.temporal_plain_date_time_difference_calendar_guard(receiver, value, operation)!
	if runtime.throwing {
		return undefined_value()
	}
	options_value := if args.len > 1 { args[1] } else { undefined_value() }
	options := runtime.temporal_plain_date_time_difference_options(options_value, operation)!
	if runtime.throwing {
		return undefined_value()
	}
	base_total := temporal_plain_date_time_epoch_nanoseconds_text(base)
	other_total := temporal_plain_date_time_epoch_nanoseconds_text(other)
	delta := if operation == 'since' {
		bigint_decimal_sub_text(base_total, other_total)
	} else {
		bigint_decimal_sub_text(other_total, base_total)
	}
	total := temporal_instant_difference_round_total(temporal_instant_signed_total(delta), options)
	parts := temporal_duration_parts_from_signed_total(total, options.largest_unit)
	return runtime.temporal_duration_object(parts, runtime.current_temporal_duration_prototype())
}

fn (mut runtime Runtime) temporal_plain_date_time_difference_calendar_guard(receiver Value, other Value, operation string) ! {
	other_calendar := if other.kind == .object && other.text == temporal_plain_date_time_name {
		temporal_calendar_id_text(other)
	} else {
		'iso8601'
	}
	if temporal_calendar_id_text(receiver) != other_calendar {
		runtime.throw_js_error('RangeError',
			'Temporal.PlainDateTime.prototype.${operation} calendars must match')
	}
}

fn (mut runtime Runtime) temporal_plain_date_time_difference_options(value Value, operation string) !TemporalInstantDifferenceOptions {
	if value.kind == .undefined {
		return temporal_plain_date_time_difference_default_options()
	}
	context := 'Temporal.PlainDateTime.prototype.${operation}'
	if !is_ecmascript_object_value(value) {
		runtime.throw_type_error('${context} options must be an object')
		return TemporalInstantDifferenceOptions{}
	}
	largest_value := runtime.object_get_property_value(value, 'largestUnit')!
	if runtime.throwing {
		return TemporalInstantDifferenceOptions{}
	}
	largest_unit := runtime.temporal_plain_date_time_difference_unit_value(largest_value, true)!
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
	smallest_unit := runtime.temporal_plain_date_time_difference_unit_value(smallest_value, false)!
	if runtime.throwing {
		return TemporalInstantDifferenceOptions{}
	}
	return runtime.temporal_plain_date_time_difference_validated_options(largest_unit,
		smallest_unit, increment, rounding_mode, context)!
}

fn temporal_plain_date_time_difference_default_options() TemporalInstantDifferenceOptions {
	return TemporalInstantDifferenceOptions{
		largest_unit:       'day'
		smallest_unit:      'nanosecond'
		rounding_increment: 1
		rounding_mode:      'trunc'
	}
}

fn (mut runtime Runtime) temporal_plain_date_time_difference_unit_value(value Value, allow_auto bool) !string {
	if value.kind == .undefined {
		return ''
	}
	text := runtime.to_js_string_value(value)!
	if runtime.throwing {
		return ''
	}
	if allow_auto && text == 'auto' {
		return 'auto'
	}
	unit := temporal_duration_normalize_total_unit(text)
	if unit == '' {
		return '#invalid'
	}
	return unit
}

fn (mut runtime Runtime) temporal_plain_date_time_difference_validated_options(largest_unit string, smallest_unit string, increment i64, rounding_mode string, context string) !TemporalInstantDifferenceOptions {
	smallest := if smallest_unit == '' { 'nanosecond' } else { smallest_unit }
	largest := if largest_unit == '' || largest_unit == 'auto' { 'day' } else { largest_unit }
	if !temporal_plain_date_time_difference_supported_unit(largest) {
		runtime.throw_js_error('RangeError', '${context} largestUnit is invalid')
		return TemporalInstantDifferenceOptions{}
	}
	if !temporal_plain_date_time_difference_supported_unit(smallest) {
		runtime.throw_js_error('RangeError', '${context} smallestUnit is invalid')
		return TemporalInstantDifferenceOptions{}
	}
	if temporal_duration_round_unit_rank(largest) > temporal_duration_round_unit_rank(smallest) {
		runtime.throw_js_error('RangeError', '${context} smallestUnit is larger than largestUnit')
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

fn temporal_plain_date_time_difference_supported_unit(unit string) bool {
	return unit == 'day' || temporal_time_unit_name(unit)
}

fn temporal_plain_date_time_epoch_nanoseconds_text(parts TemporalPlainDateTimeCompareParts) string {
	day_total := bigint_decimal_mul_text(temporal_plain_date_epoch_day(parts.date).str(),
		temporal_duration_ns_per_day_text)
	time_total := temporal_plain_date_time_day_nanoseconds(parts).str()
	return bigint_decimal_add_text(day_total, time_total)
}
