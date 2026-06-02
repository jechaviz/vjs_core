module veloscript_core

fn lexer_literal_buffer_capacity(source_len int, start int) int {
	if start >= source_len {
		return 0
	}
	remaining := source_len - start
	if remaining <= 512 {
		return remaining
	}
	if remaining <= 8192 {
		return 512
	}
	return 1024
}
