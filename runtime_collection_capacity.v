module vjs_core

import vnum

const runtime_collection_result_initial_capacity_limit = 256

fn runtime_collection_result_initial_capacity(length int) int {
	if length <= 0 {
		return 0
	}
	return vnum.min_int(length, runtime_collection_result_initial_capacity_limit)
}

fn runtime_collection_source_initial_capacity(source Value) int {
	if source.kind in [.array, .set, .map] {
		return runtime_collection_result_initial_capacity(source.items.len)
	}
	return 0
}

fn runtime_collection_append_capacity(existing int, incoming int) int {
	if existing <= 0 {
		return runtime_collection_result_initial_capacity(incoming)
	}
	return existing + runtime_collection_result_initial_capacity(incoming)
}
