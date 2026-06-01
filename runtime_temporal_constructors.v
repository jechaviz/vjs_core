module veloscript_core

fn (mut runtime Runtime) temporal_construct_exprs(native_name string, args []Expr) !Value {
	return runtime.temporal_construct_values(native_name, runtime.eval_argument_values(args)!)!
}

fn (mut runtime Runtime) temporal_construct_values(native_name string, values []Value) !Value {
	return match native_name {
		temporal_duration_native_name {
			runtime.temporal_duration_construct_values(values)!
		}
		temporal_instant_native_name {
			runtime.temporal_instant_construct_values(values)!
		}
		temporal_plain_date_native_name {
			runtime.temporal_plain_date_construct_values(values)!
		}
		temporal_plain_time_native_name {
			runtime.temporal_plain_time_construct_values(values)!
		}
		temporal_plain_date_time_native_name {
			runtime.temporal_plain_date_time_construct_values(values)!
		}
		temporal_plain_month_day_native_name {
			runtime.temporal_plain_month_day_construct_values(values)!
		}
		temporal_plain_year_month_native_name {
			runtime.temporal_plain_year_month_construct_values(values)!
		}
		temporal_zoned_date_time_native_name {
			runtime.temporal_zoned_date_time_construct_values(values)!
		}
		else {
			error('unsupported Temporal constructor ${native_name}')
		}
	}
}

fn (mut runtime Runtime) temporal_construct_values_with_new_target(native_name string, values []Value, target Value, new_target Value) !Value {
	return match native_name {
		temporal_duration_native_name {
			runtime.temporal_duration_construct_values_with_new_target(values, target, new_target)!
		}
		temporal_instant_native_name {
			result := runtime.temporal_instant_construct_values(values)!
			runtime.reflect_apply_new_target(result, target, new_target)!
		}
		temporal_plain_date_native_name {
			runtime.temporal_plain_date_construct_values_with_new_target(values, target, new_target)!
		}
		temporal_plain_time_native_name {
			result := runtime.temporal_plain_time_construct_values(values)!
			runtime.reflect_apply_new_target(result, target, new_target)!
		}
		temporal_plain_date_time_native_name {
			result := runtime.temporal_plain_date_time_construct_values(values)!
			runtime.reflect_apply_new_target(result, target, new_target)!
		}
		temporal_plain_month_day_native_name {
			result := runtime.temporal_plain_month_day_construct_values(values)!
			runtime.reflect_apply_new_target(result, target, new_target)!
		}
		temporal_plain_year_month_native_name {
			result := runtime.temporal_plain_year_month_construct_values(values)!
			runtime.reflect_apply_new_target(result, target, new_target)!
		}
		temporal_zoned_date_time_native_name {
			runtime.temporal_zoned_date_time_construct_values_with_new_target(values, target,
				new_target)!
		}
		else {
			error('unsupported Temporal constructor ${native_name}')
		}
	}
}

fn temporal_constructor_name(native_name string) string {
	return match native_name {
		temporal_duration_native_name { 'Duration' }
		temporal_instant_native_name { 'Instant' }
		temporal_plain_date_native_name { 'PlainDate' }
		temporal_plain_time_native_name { 'PlainTime' }
		temporal_plain_date_time_native_name { 'PlainDateTime' }
		temporal_plain_month_day_native_name { 'PlainMonthDay' }
		temporal_plain_year_month_native_name { 'PlainYearMonth' }
		temporal_zoned_date_time_native_name { 'ZonedDateTime' }
		else { native_name.all_after('Global.Temporal.') }
	}
}
