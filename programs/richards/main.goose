// Richards: an operating system's scheduler, simulated, run N times over.
// A Goose translation of Are We Fast Yet's benchmarks/C++/src/richards.h (Mario
// Wolczko's terms, see AWFY's LICENSE.md), changed to take its number of runs
// as an argument, to print its counts, and to leave out its tracing. Each
// run's counts go on from the last run's. A run's packets and tasks live in
// grow-only arrays of its own, and a task's function is a match on its kind
// of data, which each task holds inside its own record.
import std;
import os;

let IDLER = 0;
let WORKER = 1;
let HANDLER_A = 2;
let HANDLER_B = 3;
let DEVICE_A = 4;
let DEVICE_B = 5;

let DEVICE_PACKET_KIND = 0;
let WORK_PACKET_KIND = 1;
let DATA_SIZE = 4;

struct Packet { link: Packet?, identity: i64, kind: i64, datum: i64 = 0, data: i64[4] = [0; 4] }

struct TaskState { packet_pending: bool, task_waiting: bool, task_holding: bool }

fn running() -> TaskState { TaskState { false, false, false } }
fn waiting() -> TaskState { TaskState { false, true, false } }
fn waiting_with_packet() -> TaskState { TaskState { true, true, false } }

fn is_task_holding_or_waiting(t: TaskState) -> bool {
    t.task_holding || (!t.packet_pending && t.task_waiting)
}

fn is_waiting_with_packet(t: TaskState) -> bool {
    t.packet_pending && t.task_waiting && !t.task_holding
}

enum TaskData {
    Device { pending: Packet? },
    Handler { work_in: Packet?, device_in: Packet? },
    Idle { control: i64, count: i64 },
    Worker { destination: i64, count: i64 },
}

struct Tcb {
    state: TaskState,
    link: Tcb?,
    identity: i64,
    priority: i64,
    input: Packet?,
    data: TaskData..,
}

struct Scheduler {
    packets: Packet[>..]&,
    tasks: Tcb[>..]&,
    task_table: (Tcb?)[6],
    task_list: Tcb?,
    current_task: Tcb?,
    current_task_identity: i64,
    queue_packet_count: i64,
    hold_count: i64,
}

fn append(packet: Packet&, queue_head: Packet?) -> Packet& {
    packet.link .= null;
    guard queue_head else { return packet; }
    var mouse .= queue_head;
    loop {
        let link = mouse.link;
        guard link else { break; }
        mouse .= link;
    }
    mouse.link .= packet;
    return queue_head;
}

fn add_input_and_check_priority(t: Tcb&, packet: Packet&, old_task: Tcb&) -> Tcb? {
    let input = t.input;
    if input {
        t.input .= append(packet, input);
    } else {
        t.input .= packet;
        t.state.packet_pending = true;
        if t.priority > old_task.priority { return t; }
    }
    return old_task;
}

fn find_task(s: Scheduler&, identity: i64) -> Tcb& {
    let t = s.task_table[identity];
    guard t else { write_stderr("findTask failed\n"); exit(1); }
    return t;
}

fn current(s: Scheduler&) -> Tcb& {
    let t = s.current_task;
    guard t else { write_stderr("no current task\n"); exit(1); }
    return t;
}

fn hold_self(s: Scheduler&) -> Tcb? {
    s.hold_count += 1;
    let t .= current(s);
    t.state.task_holding = true;
    return t.link;
}

fn queue_packet(s: Scheduler&, packet: Packet&) -> Tcb? {
    let t .= find_task(s, packet.identity);
    s.queue_packet_count += 1;
    packet.link .= null;
    packet.identity = s.current_task_identity;
    return add_input_and_check_priority(t, packet, current(s));
}

fn release(s: Scheduler&, identity: i64) -> Tcb? {
    let t .= find_task(s, identity);
    t.state.task_holding = false;
    if t.priority > current(s).priority { return t; }
    return s.current_task;
}

fn mark_waiting(s: Scheduler&) -> Tcb? {
    current(s).state.task_waiting = true;
    return s.current_task;
}

fn run_task(s: Scheduler&, t: Tcb&) -> Tcb? {
    var message: Packet? = null;
    if is_waiting_with_packet(t.state) {
        let input = t.input;
        if input {
            message .= input;
            t.input .= input.link;
            t.state = if t.input { TaskState { true, false, false } } else { running() };
        }
    }
    match t.data {
        Device &d => {
            if message {
                d.pending .= message;
                hold_self(s)
            } else {
                let pending = d.pending;
                if pending {
                    d.pending .= null;
                    queue_packet(s, pending)
                } else { mark_waiting(s) }
            }
        },
        Handler &d => {
            if message {
                if message.kind == WORK_PACKET_KIND { d.work_in .= append(message, d.work_in); }
                else { d.device_in .= append(message, d.device_in); }
            }
            block {
                let work_packet = d.work_in;
                guard work_packet else { break mark_waiting(s); }
                let count = work_packet.datum;
                if count >= DATA_SIZE {
                    d.work_in .= work_packet.link;
                    break queue_packet(s, work_packet);
                }
                let device_packet = d.device_in;
                guard device_packet else { break mark_waiting(s); }
                d.device_in .= device_packet.link;
                device_packet.datum = work_packet.data[count];
                work_packet.datum = count + 1;
                queue_packet(s, device_packet)
            }
        },
        Idle &d => {
            d.count -= 1;
            if d.count == 0 { hold_self(s) }
            else if (d.control & 1) == 0 {
                d.control = d.control / 2;
                release(s, DEVICE_A)
            } else {
                d.control = (d.control / 2) ^ 53256;
                release(s, DEVICE_B)
            }
        },
        Worker &d => {
            if message {
                d.destination = if d.destination == HANDLER_A { HANDLER_B } else { HANDLER_A };
                message.identity = d.destination;
                message.datum = 0;
                for i in DATA_SIZE {
                    d.count += 1;
                    if d.count > 26 { d.count = 1; }
                    message.data[i] = 65 + d.count - 1;
                }
                queue_packet(s, message)
            } else { mark_waiting(s) }
        },
    }
}

fn create_task(s: Scheduler&, identity: i64, priority: i64, work: Packet?, state: TaskState, data: TaskData) {
    let t .= s.tasks.push(Tcb {
        state: state, link: s.task_list, identity: identity, priority: priority, input: work, data: data,
    });
    s.task_list .= t;
    s.task_table[identity] .= t;
}

fn create_packet(s: Scheduler&, link: Packet?, identity: i64, kind: i64) -> Packet& {
    return s.packets.push(Packet { link: link, identity: identity, kind: kind });
}

fn schedule(s: Scheduler&) {
    s.current_task .= s.task_list;
    loop {
        let t = s.current_task;
        guard t else { break; }
        if is_task_holding_or_waiting(t.state) {
            s.current_task .= t.link;
        } else {
            s.current_task_identity = t.identity;
            s.current_task .= run_task(s, t);
        }
    }
}

// The counts go on from those the scheduler starts with.
fn start(s: Scheduler&) -> bool {
    let queued = s.queue_packet_count;
    let held = s.hold_count;
    create_task(s, IDLER, 0, null, running(), TaskData.Idle { control: 1, count: 10000 });

    var work_q .= create_packet(s, null, WORKER, WORK_PACKET_KIND);
    work_q .= create_packet(s, work_q, WORKER, WORK_PACKET_KIND);
    create_task(s, WORKER, 1000, work_q, waiting_with_packet(), TaskData.Worker { destination: HANDLER_A, count: 0 });

    work_q .= create_packet(s, null, DEVICE_A, DEVICE_PACKET_KIND);
    work_q .= create_packet(s, work_q, DEVICE_A, DEVICE_PACKET_KIND);
    work_q .= create_packet(s, work_q, DEVICE_A, DEVICE_PACKET_KIND);
    create_task(s, HANDLER_A, 2000, work_q, waiting_with_packet(), TaskData.Handler { work_in: null, device_in: null });

    work_q .= create_packet(s, null, DEVICE_B, DEVICE_PACKET_KIND);
    work_q .= create_packet(s, work_q, DEVICE_B, DEVICE_PACKET_KIND);
    work_q .= create_packet(s, work_q, DEVICE_B, DEVICE_PACKET_KIND);
    create_task(s, HANDLER_B, 3000, work_q, waiting_with_packet(), TaskData.Handler { work_in: null, device_in: null });

    create_task(s, DEVICE_A, 4000, null, waiting(), TaskData.Device { pending: null });
    create_task(s, DEVICE_B, 5000, null, waiting(), TaskData.Device { pending: null });

    schedule(s);

    return s.queue_packet_count - queued == 23246 && s.hold_count - held == 9297;
}

fn main() {
    let runs, ok = parse_int(args()[1]);
    guard ok else { abort("usage: richards RUNS"); }
    var verified = true;
    var queued = 0;
    var held = 0;
    for run in runs {
        var packets: Packet[>..] = [];
        var tasks: Tcb[>..] = [];
        var s = Scheduler { packets: packets, tasks: tasks, queue_packet_count: queued, hold_count: held, .. };
        verified = start(s) && verified;
        queued = s.queue_packet_count;
        held = s.hold_count;
    }
    print(if verified { "verified" } else { "wrong" });
    print("packets queued: ", queued);
    print("tasks held: ", held);
}
