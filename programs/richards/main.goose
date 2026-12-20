// Richards: simulate an operating system's scheduler passing packets between tasks.
import std;
import os;

// A task's identity is also its priority: a higher one runs first.
let IDLER = 0;
let WORKER = 1;
let HANDLER_A = 2;
let HANDLER_B = 3;
let DEVICE_A = 4;
let DEVICE_B = 5;

struct Packet {
    next: Packet?,
    // The task it is sent to, and once queued, the task that sent it.
    task: i64,
    is_work: bool,
    datum: i64 = 0,
    data: i64[4] = [0; 4],
}

struct Task {
    waiting: bool = true,
    holding: bool = false,
    input: Packet? = null,
    // What each kind of task keeps between its runs.
    control: i64 = 0,              // the idler
    count: i64 = 0,                // the idler and the worker
    destination: i64 = 0,          // the worker
    work_queue: Packet? = null,    // a handler
    device_queue: Packet? = null,  // a handler
    pending: Packet? = null,       // a device
}

var packets: Packet[>..] = [];
var tasks: Task[6] = [Task { .. }; 6];
var current = 0;
var queued = 0;
var held = 0;

fn append(queue: Packet?, packet: Packet&) -> Packet& {
    packet.next .= null;
    guard queue else { return packet; }
    var last .= queue;
    loop {
        let next = last.next;
        guard next else { break; }
        last .= next;
    }
    last.next .= packet;
    return queue;
}

fn wait() -> i64 {
    tasks[current].waiting = true;
    return current;
}

fn hold() -> i64 {
    held++;
    tasks[current].holding = true;
    return current - 1;
}

fn release(task: i64) -> i64 {
    tasks[task].holding = false;
    return max(task, current);
}

// A task sent a packet runs next if it had none queued and comes first.
fn send(packet: Packet&) -> i64 {
    let task = packet.task;
    queued++;
    packet.task = current;
    let had_none = !tasks[task].input;
    tasks[task].input .= append(tasks[task].input, packet);
    return if had_none { max(task, current) } else { current };
}

fn run_idler(t: Task&) -> i64 {
    t.count--;
    if t.count == 0 { return hold(); }
    if t.control % 2 == 0 {
        t.control /= 2;
        return release(DEVICE_A);
    }
    t.control = t.control / 2 ^ 53256;
    return release(DEVICE_B);
}

// Fills a work packet with the next four letters and sends it to the other handler.
fn run_worker(t: Task&, packet: Packet?) -> i64 {
    guard packet else { return wait(); }
    t.destination = if t.destination == HANDLER_A { HANDLER_B } else { HANDLER_A };
    packet.task = t.destination;
    packet.datum = 0;
    for i in 4 {
        t.count = t.count % 26 + 1;
        packet.data[i] = 'A' + t.count - 1;
    }
    return send(packet);
}

// Gives a device packet the next letter of the first work packet and sends it
// on, and sends a work packet with no letters left back to the worker.
fn run_handler(t: Task&, packet: Packet?) -> i64 {
    if packet {
        if packet.is_work { t.work_queue .= append(t.work_queue, packet); }
        else { t.device_queue .= append(t.device_queue, packet); }
    }
    let work = t.work_queue;
    guard work else { return wait(); }
    if work.datum == 4 {
        t.work_queue .= work.next;
        return send(work);
    }
    let device = t.device_queue;
    guard device else { return wait(); }
    t.device_queue .= device.next;
    device.datum = work.data[work.datum];
    work.datum++;
    return send(device);
}

// Keeps a packet until the idler releases the device, then sends it back.
fn run_device(t: Task&, packet: Packet?) -> i64 {
    if packet {
        t.pending .= packet;
        return hold();
    }
    let pending = t.pending;
    guard pending else { return wait(); }
    t.pending .= null;
    return send(pending);
}

fn run(task: i64) -> i64 {
    let t .= tasks[task];
    var packet: Packet? = null;
    let input = t.input;
    if t.waiting && input {
        packet .= input;
        t.input .= input.next;
        t.waiting = false;
    }
    current = task;
    if task == IDLER { return run_idler(t); }
    if task == WORKER { return run_worker(t, packet); }
    if task == HANDLER_A || task == HANDLER_B { return run_handler(t, packet); }
    return run_device(t, packet);
}

fn new_queue(count: i64, task: i64, is_work: bool) -> Packet? {
    var queue: Packet? = null;
    for i in count { queue .= append(queue, packets.push(Packet { next: null, task: task, is_work: is_work })); }
    return queue;
}

fn main() {
    let count, ok = parse_int(args()[1]);
    guard ok else { abort("usage: richards COUNT"); }
    tasks[IDLER] = Task { waiting: false, control: 1, count: count, .. };
    tasks[WORKER] = Task { input: new_queue(2, WORKER, true), destination: HANDLER_A, .. };
    tasks[HANDLER_A] = Task { input: new_queue(3, DEVICE_A, false), .. };
    tasks[HANDLER_B] = Task { input: new_queue(3, DEVICE_B, false), .. };

    var task = DEVICE_B;
    while task >= 0 {
        let t .= tasks[task];
        if t.holding || (t.waiting && !t.input) { task--; } else { task = run(task); }
    }
    print(queued, " ", held);
}
