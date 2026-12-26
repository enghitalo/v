// A cast to a generic float type converts the result of a method call, whatever its type.
struct Source {
	text string
}

fn (s Source) number() f64 {
	return s.text.f64()
}

fn (s Source) count() i64 {
	return s.text.i64()
}

struct Box[T] {
	value T
}

fn (b Box[T]) get() T {
	return b.value
}

fn (b Box[T]) to[U]() U {
	return U(b.get())
}

fn parse[T](text string) T {
	$if T is $float {
		return T(text.f64())
	} $else {
		return T(text.int())
	}
}

fn local[T](s Source) T {
	x := T(s.number())
	return x
}

fn option[T](s Source) ?T {
	return T(s.number())
}

fn several[T](s Source) (T, T) {
	return T(s.number()), T(s.count())
}

fn list[T](s Source) []T {
	return [T(s.number()), T(s.count()), T(1)]
}

fn wrapped[T](s Source) T {
	return T((s.number())) + T(unsafe { s.number() })
}

fn twice[T](s Source) T {
	return T(f64(T(s.number())))
}

fn text[T](s Source) string {
	return '${T(s.number())}'
}

type Celsius = f32

fn test_a_method_call_in_a_cast_to_a_generic_float() {
	assert parse[f32]('2.5') == f32(2.5)
	assert parse[f64]('2.5') == 2.5
	assert parse[int]('2') == 2
	s := Source{
		text: '2.5'
	}
	assert local[f32](s) == f32(2.5)
	assert option[f32](s)? == f32(2.5)
	a, b := several[f32](s)
	assert a == f32(2.5)
	assert b == f32(2)
	assert list[f32](s) == [f32(2.5), 2, 1]
	assert wrapped[f32](s) == f32(5)
	assert twice[f32](s) == f32(2.5)
	assert text[f32](s) == '2.5'
	assert local[Celsius](s) == Celsius(2.5)
	assert Box[f64]{2.5}.to[f32]() == f32(2.5)
	assert Box[int]{2}.to[f32]() == f32(2)
}

fn test_the_cast_still_loses_the_digits_that_f32_does_not_have() {
	s := Source{
		text: '0.1'
	}
	assert f64(local[f32](s)) != 0.1
	assert f64(local[f32](s)) == f64(f32(0.1))
}

struct Holder {
	value f64
}

fn (h &Holder) ref() &f64 {
	return unsafe { &h.value }
}

fn from_ref[T](h &Holder) T {
	return T(h.ref())
}

fn test_a_call_that_returns_a_pointer_is_still_dereferenced() {
	h := &Holder{
		value: 2.5
	}
	assert f64(h.ref()) == 2.5
	assert f32(h.ref()) == f32(2.5)
	assert from_ref[f64](h) == 2.5
}

fn count_as[T](items []string) T {
	return T(items.len)
}

fn test_the_cast_still_gives_a_generic_call_its_type() {
	assert f32(count_as(['a'])) == f32(1)
	assert f64(count_as(['a', 'b'])) == 2.0
}
