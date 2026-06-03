module veloscript_core

const runtime_array_result_initial_capacity_limit = 256

fn runtime_array_result_initial_capacity(length int) int {
	if length <= 0 {
		return 0
	}
	return min_int(length, runtime_array_result_initial_capacity_limit)
}
