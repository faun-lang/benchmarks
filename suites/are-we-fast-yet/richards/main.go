// Richards: an operating system's scheduler, simulated, run N times over.
// A Go translation of Are We Fast Yet's benchmarks/C++/src/richards.h (Mario
// Wolczko's terms, see AWFY's LICENSE.md), changed to take its number of runs
// as an argument, to print its counts, and to leave out its tracing. Each
// run's counts go on from the last run's. A task's function is a closure over
// its own data record.
package main

import (
	"fmt"
	"os"
	"strconv"
)

const (
	idler = iota
	worker
	handlerA
	handlerB
	deviceA
	deviceB
	numTypes
)

const (
	devicePacketKind = 0
	workPacketKind   = 1
	dataSize         = 4
)

type Packet struct {
	link     *Packet
	identity int
	kind     int
	datum    int
	data     [dataSize]int
}

type TaskState struct {
	packetPending bool
	taskWaiting   bool
	taskHolding   bool
}

func running() TaskState           { return TaskState{false, false, false} }
func waiting() TaskState           { return TaskState{false, true, false} }
func waitingWithPacket() TaskState { return TaskState{true, true, false} }

func (t *TaskState) isTaskHoldingOrWaiting() bool {
	return t.taskHolding || (!t.packetPending && t.taskWaiting)
}

func (t *TaskState) isWaitingWithPacket() bool {
	return t.packetPending && t.taskWaiting && !t.taskHolding
}

type Tcb struct {
	TaskState
	link     *Tcb
	identity int
	priority int
	input    *Packet
	function func(work *Packet) *Tcb
}

func appendPacket(packet, queueHead *Packet) *Packet {
	packet.link = nil
	if queueHead == nil {
		return packet
	}
	mouse := queueHead
	for mouse.link != nil {
		mouse = mouse.link
	}
	mouse.link = packet
	return queueHead
}

func (t *Tcb) addInputAndCheckPriority(packet *Packet, oldTask *Tcb) *Tcb {
	if t.input == nil {
		t.input = packet
		t.packetPending = true
		if t.priority > oldTask.priority {
			return t
		}
	} else {
		t.input = appendPacket(packet, t.input)
	}
	return oldTask
}

func (t *Tcb) runTask() *Tcb {
	var message *Packet
	if t.isWaitingWithPacket() {
		message = t.input
		t.input = message.link
		if t.input == nil {
			t.TaskState = running()
		} else {
			t.TaskState = TaskState{true, false, false}
		}
	}
	return t.function(message)
}

type Scheduler struct {
	taskList            *Tcb
	currentTask         *Tcb
	currentTaskIdentity int
	taskTable           [numTypes]*Tcb
	queuePacketCount    int
	holdCount           int
}

func (s *Scheduler) createTask(identity, priority int, work *Packet, state TaskState, function func(*Packet) *Tcb) {
	t := &Tcb{state, s.taskList, identity, priority, work, function}
	s.taskList = t
	s.taskTable[identity] = t
}

func (s *Scheduler) createDevice(identity, priority int, work *Packet, state TaskState) {
	var pending *Packet
	s.createTask(identity, priority, work, state, func(work *Packet) *Tcb {
		if work == nil {
			work = pending
			if work == nil {
				return s.markWaiting()
			}
			pending = nil
			return s.queuePacket(work)
		}
		pending = work
		return s.holdSelf()
	})
}

func (s *Scheduler) createHandler(identity, priority int, work *Packet, state TaskState) {
	var workIn, deviceIn *Packet
	s.createTask(identity, priority, work, state, func(work *Packet) *Tcb {
		if work != nil {
			if work.kind == workPacketKind {
				workIn = appendPacket(work, workIn)
			} else {
				deviceIn = appendPacket(work, deviceIn)
			}
		}
		workPacket := workIn
		if workPacket == nil {
			return s.markWaiting()
		}
		count := workPacket.datum
		if count >= dataSize {
			workIn = workPacket.link
			return s.queuePacket(workPacket)
		}
		devicePacket := deviceIn
		if devicePacket == nil {
			return s.markWaiting()
		}
		deviceIn = devicePacket.link
		devicePacket.datum = workPacket.data[count]
		workPacket.datum = count + 1
		return s.queuePacket(devicePacket)
	})
}

func (s *Scheduler) createIdler(identity, priority int, work *Packet, state TaskState) {
	control, count := 1, 10000
	s.createTask(identity, priority, work, state, func(*Packet) *Tcb {
		count--
		if count == 0 {
			return s.holdSelf()
		}
		if control&1 == 0 {
			control = control / 2
			return s.release(deviceA)
		}
		control = (control / 2) ^ 53256
		return s.release(deviceB)
	})
}

func (s *Scheduler) createWorker(identity, priority int, work *Packet, state TaskState) {
	destination, count := handlerA, 0
	s.createTask(identity, priority, work, state, func(work *Packet) *Tcb {
		if work == nil {
			return s.markWaiting()
		}
		if destination == handlerA {
			destination = handlerB
		} else {
			destination = handlerA
		}
		work.identity = destination
		work.datum = 0
		for i := 0; i < dataSize; i++ {
			count++
			if count > 26 {
				count = 1
			}
			work.data[i] = 65 + count - 1
		}
		return s.queuePacket(work)
	})
}

func createPacket(link *Packet, identity, kind int) *Packet {
	return &Packet{link: link, identity: identity, kind: kind}
}

func (s *Scheduler) findTask(identity int) *Tcb {
	t := s.taskTable[identity]
	if t == nil {
		panic("findTask failed")
	}
	return t
}

func (s *Scheduler) holdSelf() *Tcb {
	s.holdCount++
	s.currentTask.taskHolding = true
	return s.currentTask.link
}

func (s *Scheduler) queuePacket(packet *Packet) *Tcb {
	t := s.findTask(packet.identity)
	s.queuePacketCount++
	packet.link = nil
	packet.identity = s.currentTaskIdentity
	return t.addInputAndCheckPriority(packet, s.currentTask)
}

func (s *Scheduler) release(identity int) *Tcb {
	t := s.findTask(identity)
	t.taskHolding = false
	if t.priority > s.currentTask.priority {
		return t
	}
	return s.currentTask
}

func (s *Scheduler) markWaiting() *Tcb {
	s.currentTask.taskWaiting = true
	return s.currentTask
}

func (s *Scheduler) schedule() {
	s.currentTask = s.taskList
	for s.currentTask != nil {
		if s.currentTask.isTaskHoldingOrWaiting() {
			s.currentTask = s.currentTask.link
		} else {
			s.currentTaskIdentity = s.currentTask.identity
			s.currentTask = s.currentTask.runTask()
		}
	}
}

// The counts go on from those the scheduler starts with.
func (s *Scheduler) start() bool {
	queued, held := s.queuePacketCount, s.holdCount
	s.createIdler(idler, 0, nil, running())

	workQ := createPacket(nil, worker, workPacketKind)
	workQ = createPacket(workQ, worker, workPacketKind)
	s.createWorker(worker, 1000, workQ, waitingWithPacket())

	workQ = createPacket(nil, deviceA, devicePacketKind)
	workQ = createPacket(workQ, deviceA, devicePacketKind)
	workQ = createPacket(workQ, deviceA, devicePacketKind)
	s.createHandler(handlerA, 2000, workQ, waitingWithPacket())

	workQ = createPacket(nil, deviceB, devicePacketKind)
	workQ = createPacket(workQ, deviceB, devicePacketKind)
	workQ = createPacket(workQ, deviceB, devicePacketKind)
	s.createHandler(handlerB, 3000, workQ, waitingWithPacket())

	s.createDevice(deviceA, 4000, nil, waiting())
	s.createDevice(deviceB, 5000, nil, waiting())

	s.schedule()

	return s.queuePacketCount-queued == 23246 && s.holdCount-held == 9297
}

func main() {
	runs := 0
	if len(os.Args) > 1 {
		runs, _ = strconv.Atoi(os.Args[1])
	}
	if runs <= 0 {
		fmt.Fprintln(os.Stderr, "usage: richards RUNS")
		os.Exit(2)
	}
	verified := true
	queued, held := 0, 0
	for i := 0; i < runs; i++ {
		s := &Scheduler{queuePacketCount: queued, holdCount: held}
		verified = s.start() && verified
		queued = s.queuePacketCount
		held = s.holdCount
	}
	if verified {
		fmt.Println("verified")
	} else {
		fmt.Println("wrong")
	}
	fmt.Printf("packets queued: %d\n", queued)
	fmt.Printf("tasks held: %d\n", held)
}
