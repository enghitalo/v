import box

struct Loop {
	id   string
	text string
}

type Loops = []Loop

fn items() []Loop {
	return [Loop{'a', 'one'}, Loop{'b', 'two'}]
}

fn item() Loop {
	return Loop{'c', 'three'}
}

fn by_id() map[string]Loop {
	return {
		'c': item()
	}
}

fn nested() [][]Loop {
	return [items()]
}

fn alias() Loops {
	return items()
}

fn test_a_list_of_a_main_type() {
	p := box.bound(items)
	assert p.get() == items()
	assert p.local() == items()
	assert p.option()? == items()
	assert p.list() == [items()]
	own, loops := p.own()
	assert own == items()
	assert loops[1].n == 2
	one, one_loops := box.bound(item).own()
	assert one == item()
	assert one_loops[0].n == 1
}

fn test_a_main_type() {
	p := box.bound(item)
	assert p.get() == item()
	assert p.local() == item()
	assert p.option()? == item()
	assert p.list() == [item()]
}

fn test_other_containers_of_a_main_type() {
	assert box.bound(by_id).get()['c'].text == 'three'
	assert box.bound(nested).get()[0][1].text == 'two'
	assert box.bound(alias).get()[1].text == 'two'
}

fn test_the_type_of_the_module() {
	p := box.bound(box.loops)
	assert p.get()[1].n == 6
	assert p.local()[1].n == 6
	assert p.list()[0][0].n == 5
}
