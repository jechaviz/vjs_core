module veloscript_core

import time

const temporal_now_name = 'Temporal.Now'

fn builtin_temporal_now_object() Value {
	tag_key := property_key(symbol_to_string_tag_value())
	mut hidden := {
		'instant':          temporal_now_function('instant', 0)
		'plainDateISO':     temporal_now_function('plainDateISO', 0)
		'plainDateTimeISO': temporal_now_function('plainDateTimeISO', 0)
		'plainTimeISO':     temporal_now_function('plainTimeISO', 0)
		'timeZoneId':       temporal_now_function('timeZoneId', 0)
		'zonedDateTimeISO': temporal_now_function('zonedDateTimeISO', 0)
		tag_key:            string_value(temporal_now_name)
	}
	hidden[descriptor_writable_key(tag_key)] = bool_value(false)
	return object_value_with_prototype({}, hidden, builtin_object_prototype_object(),
		temporal_now_name)
}

fn temporal_now_function(name string, length int) Value {
	return function_with_metadata(native_function_value('${temporal_now_name}.${name}', 0), name,
		length)
}

fn is_temporal_now_native(name string) bool {
	return name.starts_with('${temporal_now_name}.')
}

fn (mut runtime Runtime) call_temporal_now_values(name string, args []Value) !Value {
	if name in ['plainDateISO', 'plainDateTimeISO', 'plainTimeISO', 'zonedDateTimeISO'] {
		runtime.temporal_now_validate_time_zone_arg(name, args)!
		if runtime.throwing {
			return undefined_value()
		}
	}
	now := time.now()
	return match name {
		'instant' {
			runtime.temporal_instant_object(temporal_now_epoch_nanoseconds(now),
				runtime.current_temporal_instant_prototype())
		}
		'plainDateISO' {
			runtime.temporal_plain_date_object(TemporalPlainDateParts{
				year:  now.year
				month: now.month
				day:   now.day
			}, runtime.current_temporal_plain_date_prototype())
		}
		'plainDateTimeISO' {
			runtime.temporal_calendar_carrier_object({
				'year':     number_value(now.year)
				'month':    number_value(now.month)
				'day':      number_value(now.day)
				'calendar': string_value('iso8601')
			}, temporal_plain_date_time_name,
				runtime.current_temporal_calendar_carrier_prototype(temporal_plain_date_time_name))
		}
		'plainTimeISO' {
			runtime.temporal_plain_time_object(TemporalPlainTimeParts{
				hour:        now.hour
				minute:      now.minute
				second:      now.second
				millisecond: now.nanosecond / 1_000_000
				microsecond: (now.nanosecond / 1_000) % 1000
				nanosecond:  now.nanosecond % 1000
			}, runtime.current_temporal_plain_time_prototype())
		}
		'timeZoneId' {
			string_value('UTC')
		}
		'zonedDateTimeISO' {
			time_zone_id := temporal_now_time_zone_id_from_args(args)
			runtime.temporal_zoned_date_time_object(temporal_now_epoch_nanoseconds(now),
				string_value(time_zone_id), string_value('iso8601'),
				runtime.current_temporal_zoned_date_time_prototype())
		}
		else {
			error('unsupported ${temporal_now_name}.${name}')
		}
	}
}

fn temporal_now_time_zone_id_from_args(args []Value) string {
	if args.len == 0 || args[0].kind == .undefined || args[0].kind != .str {
		return 'UTC'
	}
	return temporal_time_zone_string_id(args[0].text) or { 'UTC' }
}

fn (mut runtime Runtime) temporal_now_validate_time_zone_arg(name string, args []Value) ! {
	if args.len == 0 || args[0].kind == .undefined {
		return
	}
	if args[0].kind != .str {
		runtime.throw_type_error('${temporal_now_name}.${name} timeZone must be a string')
		return
	}
	if !temporal_time_zone_string_valid(args[0].text) {
		runtime.throw_js_error('RangeError', '${temporal_now_name}.${name} invalid timeZone')
	}
}

fn temporal_now_epoch_nanoseconds(now time.Time) Value {
	return bigint_value(bigint_decimal_mul_text(now.unix_milli().str(), '1000000'))
}
