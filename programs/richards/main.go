// Richards: simulate an operating system's scheduler passing packets between tasks.
package main

import (
	"fmt"
	"os"
	"strconv"
)

// A task's identity is also its priority: a higher one runs first.
const (
	idler = iota
	worker
	handlerA
	handlerB
	deviceA
	deviceB
)

type packet struct {
	next *packet
	// The task it is sent to, and once queued, the task that sent it.
	task   int
	isWork bool
	datum  int
	data   [4]byte
}

type task struct {
	waiting, holding bool
	input            *packet
	// What each kind of task keeps between its runs.
	control, count         int     // the idler
	destination            int     // the worker, with count
	workQueue, deviceQueue *packet // a handler
	pending                *packet // a device
}

var (
	tasks        [6]task
	current      int
	queued, held int
)

func appendPacket(queue, p *packet) *packet {
	p.next = nil
	if queue == nil {
		return p
	}
	last := queue
	for last.next != nil {
		last = last.next
	}
	last.next = p
	return queue
}

func wait() int {
	tasks[current].waiting = true
	return current
}

func hold() int {
	held++
	tasks[current].holding = true
	return current - 1
}

func release(t int) int {
	tasks[t].holding = false
	return max(t, current)
}

// A task sent a packet runs next if it had none queued and comes first.
func send(p *packet) int {
	t := p.task
	queued++
	p.task = current
	hadNone := tasks[t].input == nil
	tasks[t].input = appendPacket(tasks[t].input, p)
	if hadNone {
		return max(t, current)
	}
	return current
}

func runIdler(t *task) int {
	t.count--
	if t.count == 0 {
		return hold()
	}
	if t.control%2 == 0 {
		t.control /= 2
		return release(deviceA)
	}
	t.control = t.control/2 ^ 53256
	return release(deviceB)
}

// Fills a work packet with the next four letters and sends it to the other handler.
func runWorker(t *task, work *packet) int {
	if work == nil {
		return wait()
	}
	if t.destination == handlerA {
		t.destination = handlerB
	} else {
		t.destination = handlerA
	}
	work.task = t.destination
	work.datum = 0
	for i := range work.data {
		t.count = t.count%26 + 1
		work.data[i] = byte('A' + t.count - 1)
	}
	return send(work)
}

// Gives a device packet the next letter of the first work packet and sends it
// on, and sends a work packet with no letters left back to the worker.
func runHandler(t *task, p *packet) int {
	if p != nil {
		if p.isWork {
			t.workQueue = appendPacket(t.workQueue, p)
		} else {
			t.deviceQueue = appendPacket(t.deviceQueue, p)
		}
	}
	work := t.workQueue
	if work == nil {
		return wait()
	}
	if work.datum == 4 {
		t.workQueue = work.next
		return send(work)
	}
	device := t.deviceQueue
	if device == nil {
		return wait()
	}
	t.deviceQueue = device.next
	device.datum = int(work.data[work.datum])
	work.datum++
	return send(device)
}

// Keeps a packet until the idler releases the device, then sends it back.
func runDevice(t *task, p *packet) int {
	if p != nil {
		t.pending = p
		return hold()
	}
	if t.pending == nil {
		return wait()
	}
	p, t.pending = t.pending, nil
	return send(p)
}

func run(id int) int {
	t := &tasks[id]
	var p *packet
	if t.waiting && t.input != nil {
		p = t.input
		t.input = p.next
		t.waiting = false
	}
	current = id
	switch id {
	case idler:
		return runIdler(t)
	case worker:
		return runWorker(t, p)
	case handlerA, handlerB:
		return runHandler(t, p)
	}
	return runDevice(t, p)
}

func packets(count, t int, isWork bool) *packet {
	var queue *packet
	for range count {
		queue = appendPacket(queue, &packet{task: t, isWork: isWork})
	}
	return queue
}

func main() {
	count, _ := strconv.Atoi(os.Args[1])
	tasks[idler] = task{control: 1, count: count}
	tasks[worker] = task{waiting: true, input: packets(2, worker, true), destination: handlerA}
	tasks[handlerA] = task{waiting: true, input: packets(3, deviceA, false)}
	tasks[handlerB] = task{waiting: true, input: packets(3, deviceB, false)}
	tasks[deviceA] = task{waiting: true}
	tasks[deviceB] = task{waiting: true}

	for id := deviceB; id >= 0; {
		t := &tasks[id]
		if t.holding || (t.waiting && t.input == nil) {
			id--
		} else {
			id = run(id)
		}
	}
	fmt.Println(queued, held)
}
