module vjs_core

import vnum

const runtime_array_result_initial_capacity_limit = 256

fn runtime_array_result_initial_capacity(length int) int {
	if length <= 0 {
		return 0
	}
	return vnum.min_int(length, runtime_array_result_initial_capacity_limit)
}

fn runtime_array_result_initial_capacity_from_number(length f64) int {
	if is_nan_number(length) || length <= 0 {
		return 0
	}
	if !is_finite_number(length) || length >= f64(runtime_array_result_initial_capacity_limit) {
		return runtime_array_result_initial_capacity_limit
	}
	return int(length)
}

fn runtime_array_source_initial_capacity(source Value) int {
	if source.kind in [.array, .set, .map] {
		return runtime_array_result_initial_capacity(source.items.len)
	}
	return 0
}
