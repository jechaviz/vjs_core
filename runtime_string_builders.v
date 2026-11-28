module vjs_core

import vnum

const runtime_join_builder_max_capacity = 1048576

fn runtime_join_builder_capacity(length int, separator_len int, budget int) int {
	if length <= 0 {
		return 0
	}
	mut unit := separator_len + 4
	if unit < 8 {
		unit = 8
	}
	mut cap := runtime_saturating_product(length, unit, runtime_join_builder_max_capacity)
	if budget > 0 {
		cap = vnum.min_int(cap, vnum.min_int(budget, runtime_join_builder_max_capacity))
	}
	return cap
}

fn runtime_saturating_product(left int, right int, cap int) int {
	if left <= 0 || right <= 0 {
		return 0
	}
	if cap > 0 && left > cap / right {
		return cap
	}
	return left * right
}
