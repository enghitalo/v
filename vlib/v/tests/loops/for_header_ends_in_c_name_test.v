#include <errno.h>

struct Counter {
mut:
	n int
}

fn (mut c Counter) step() int {
	c.n++
	return if c.n < 3 { C.EINTR } else { 0 }
}

fn step(mut c Counter) int {
	return c.step()
}

fn (mut c Counter) step_below(limit int) bool {
	c.n++
	return c.n < limit
}

fn test_condition() {
	mut c := Counter{}
	for step(mut c) == C.EINTR {
	}
	assert c.n == 3
}

fn test_condition_after_and() {
	mut c := Counter{}
	for c.n < 10 && c.step() == C.EINTR {
	}
	assert c.n == 3
}

fn test_c_style_condition() {
	mut c := Counter{}
	for i := 0; c.step() == C.EINTR; {
	}
	assert c.n == 3
	c.n = 0
	for ; c.step() == C.EINTR; {
	}
	assert c.n == 3
	c.n = 0
	for a, b := 1, 2; c.step() == C.EINTR; {
	}
	assert c.n == 3
}

fn test_c_style_post_clause() {
	mut c := Counter{}
	mut last := 0
	for ; c.step_below(3); last = C.EINTR {
	}
	assert c.n == 3
	assert last == C.EINTR
}

fn test_range_end() {
	mut c := Counter{}
	for _ in 0 .. C.EINTR {
	}
	for _ in 0 .. C.EINTR {
		c.n++
	}
	assert c.n == C.EINTR
}

fn test_lower_case_c_name() {
	mut c := Counter{}
	C.errno = 3
	for c.n != C.errno {
		c.n++
	}
	assert c.n == 3
	C.errno = 0
	for c.n < 3 && c.step() != C.errno {
	}
	assert c.n == 3
}

fn test_comment_as_the_body() {
	mut c := Counter{}
	for c.step() == C.EINTR {
		// again
	}
	assert c.n == 3
}

fn test_one_line_loop() {
	mut c := Counter{}
	// vfmt off
	if c.n == 0 { for c.step() == C.EINTR {} }
	// vfmt on
	assert c.n == 3
}

fn test_attached_struct_init_in_condition() {
	mut c := Counter{}
	for c != Counter{
		n: 2
	} {
		c.n++
	}
	assert c.n == 2
}
