// Richards: an operating system's scheduler, simulated, run N times over.
// A Rust translation of Are We Fast Yet's benchmarks/C++/src/richards.h (Mario
// Wolczko's terms, see AWFY's LICENSE.md), changed to take its number of runs
// as an argument, to print its counts, and to leave out its tracing. Each
// run's counts go on from the last run's. Packets and tasks live in vectors
// and link to each other by index, and a task's function is a match on its
// kind of data.

const IDLER: usize = 0;
const WORKER: usize = 1;
const HANDLER_A: usize = 2;
const HANDLER_B: usize = 3;
const DEVICE_A: usize = 4;
const DEVICE_B: usize = 5;

const DEVICE_PACKET_KIND: i32 = 0;
const WORK_PACKET_KIND: i32 = 1;
const DATA_SIZE: usize = 4;

struct Packet {
    link: Option<usize>,
    identity: usize,
    kind: i32,
    datum: i32,
    data: [i32; DATA_SIZE],
}

#[derive(Clone, Copy)]
struct TaskState {
    packet_pending: bool,
    task_waiting: bool,
    task_holding: bool,
}

impl TaskState {
    fn running() -> Self {
        TaskState {
            packet_pending: false,
            task_waiting: false,
            task_holding: false,
        }
    }

    fn waiting() -> Self {
        TaskState {
            packet_pending: false,
            task_waiting: true,
            task_holding: false,
        }
    }

    fn waiting_with_packet() -> Self {
        TaskState {
            packet_pending: true,
            task_waiting: true,
            task_holding: false,
        }
    }

    fn is_task_holding_or_waiting(&self) -> bool {
        self.task_holding || (!self.packet_pending && self.task_waiting)
    }

    fn is_waiting_with_packet(&self) -> bool {
        self.packet_pending && self.task_waiting && !self.task_holding
    }
}

enum TaskData {
    Device {
        pending: Option<usize>,
    },
    Handler {
        work_in: Option<usize>,
        device_in: Option<usize>,
    },
    Idle {
        control: i32,
        count: i32,
    },
    Worker {
        destination: usize,
        count: i32,
    },
}

struct Tcb {
    state: TaskState,
    link: Option<usize>,
    identity: usize,
    priority: i32,
    input: Option<usize>,
    data: TaskData,
}

struct Scheduler {
    packets: Vec<Packet>,
    task_table: Vec<Option<Tcb>>,
    task_list: Option<usize>,
    current_task: Option<usize>,
    current_task_identity: usize,
    queue_packet_count: i64,
    hold_count: i64,
}

impl Scheduler {
    fn new(queue_packet_count: i64, hold_count: i64) -> Self {
        Scheduler {
            packets: Vec::new(),
            task_table: (0..6).map(|_| None).collect(),
            task_list: None,
            current_task: None,
            current_task_identity: 0,
            queue_packet_count,
            hold_count,
        }
    }

    fn task(&mut self, identity: usize) -> &mut Tcb {
        self.task_table[identity].as_mut().expect("findTask failed")
    }

    fn current(&mut self) -> &mut Tcb {
        let identity = self.current_task.expect("no current task");
        self.task(identity)
    }

    fn append(&mut self, packet: usize, queue_head: Option<usize>) -> Option<usize> {
        self.packets[packet].link = None;
        let Some(head) = queue_head else {
            return Some(packet);
        };
        let mut mouse = head;
        while let Some(link) = self.packets[mouse].link {
            mouse = link;
        }
        self.packets[mouse].link = Some(packet);
        Some(head)
    }

    fn create_packet(&mut self, link: Option<usize>, identity: usize, kind: i32) -> Option<usize> {
        self.packets.push(Packet {
            link,
            identity,
            kind,
            datum: 0,
            data: [0; DATA_SIZE],
        });
        Some(self.packets.len() - 1)
    }

    fn create_task(
        &mut self,
        identity: usize,
        priority: i32,
        work: Option<usize>,
        state: TaskState,
        data: TaskData,
    ) {
        let link = self.task_list;
        self.task_table[identity] = Some(Tcb {
            state,
            link,
            identity,
            priority,
            input: work,
            data,
        });
        self.task_list = Some(identity);
    }

    fn hold_self(&mut self) -> Option<usize> {
        self.hold_count += 1;
        let current = self.current();
        current.state.task_holding = true;
        current.link
    }

    fn queue_packet(&mut self, packet: usize) -> Option<usize> {
        let identity = self.packets[packet].identity;
        self.task(identity);
        self.queue_packet_count += 1;
        self.packets[packet].link = None;
        self.packets[packet].identity = self.current_task_identity;
        self.add_input_and_check_priority(identity, packet)
    }

    fn add_input_and_check_priority(&mut self, identity: usize, packet: usize) -> Option<usize> {
        let old_task = self.current_task;
        let old_priority = self.current().priority;
        let input = self.task(identity).input;
        if input.is_none() {
            let t = self.task(identity);
            t.input = Some(packet);
            t.state.packet_pending = true;
            if t.priority > old_priority {
                return Some(identity);
            }
        } else {
            let input = self.append(packet, input);
            self.task(identity).input = input;
        }
        old_task
    }

    fn release(&mut self, identity: usize) -> Option<usize> {
        let current_priority = self.current().priority;
        let t = self.task(identity);
        t.state.task_holding = false;
        if t.priority > current_priority {
            Some(identity)
        } else {
            self.current_task
        }
    }

    fn mark_waiting(&mut self) -> Option<usize> {
        self.current().state.task_waiting = true;
        self.current_task
    }

    fn run_task(&mut self, identity: usize) -> Option<usize> {
        let mut message = None;
        if self.task(identity).state.is_waiting_with_packet() {
            message = self.task(identity).input;
            let next = self.packets[message.unwrap()].link;
            let t = self.task(identity);
            t.input = next;
            t.state = if next.is_none() {
                TaskState::running()
            } else {
                TaskState {
                    packet_pending: true,
                    task_waiting: false,
                    task_holding: false,
                }
            };
        }
        match self.task(identity).data {
            TaskData::Device { .. } => self.device(identity, message),
            TaskData::Handler { .. } => self.handler(identity, message),
            TaskData::Idle { .. } => self.idler(identity),
            TaskData::Worker { .. } => self.worker(identity, message),
        }
    }

    fn device(&mut self, identity: usize, work: Option<usize>) -> Option<usize> {
        let TaskData::Device { pending } = self.task(identity).data else {
            unreachable!()
        };
        match work {
            None => match pending {
                None => self.mark_waiting(),
                Some(packet) => {
                    self.task(identity).data = TaskData::Device { pending: None };
                    self.queue_packet(packet)
                }
            },
            Some(packet) => {
                self.task(identity).data = TaskData::Device {
                    pending: Some(packet),
                };
                self.hold_self()
            }
        }
    }

    fn handler(&mut self, identity: usize, work: Option<usize>) -> Option<usize> {
        let TaskData::Handler {
            mut work_in,
            mut device_in,
        } = self.task(identity).data
        else {
            unreachable!()
        };
        if let Some(packet) = work {
            if self.packets[packet].kind == WORK_PACKET_KIND {
                work_in = self.append(packet, work_in);
            } else {
                device_in = self.append(packet, device_in);
            }
        }
        let result = 'step: {
            let Some(work_packet) = work_in else {
                break 'step self.mark_waiting();
            };
            let count = self.packets[work_packet].datum;
            if count as usize >= DATA_SIZE {
                work_in = self.packets[work_packet].link;
                break 'step self.queue_packet(work_packet);
            }
            let Some(device_packet) = device_in else {
                break 'step self.mark_waiting();
            };
            device_in = self.packets[device_packet].link;
            self.packets[device_packet].datum = self.packets[work_packet].data[count as usize];
            self.packets[work_packet].datum = count + 1;
            self.queue_packet(device_packet)
        };
        self.task(identity).data = TaskData::Handler { work_in, device_in };
        result
    }

    fn idler(&mut self, identity: usize) -> Option<usize> {
        let TaskData::Idle { control, count } = self.task(identity).data else {
            unreachable!()
        };
        let count = count - 1;
        if count == 0 {
            self.task(identity).data = TaskData::Idle { control, count };
            return self.hold_self();
        }
        if control & 1 == 0 {
            self.task(identity).data = TaskData::Idle {
                control: control / 2,
                count,
            };
            return self.release(DEVICE_A);
        }
        self.task(identity).data = TaskData::Idle {
            control: (control / 2) ^ 53256,
            count,
        };
        self.release(DEVICE_B)
    }

    fn worker(&mut self, identity: usize, work: Option<usize>) -> Option<usize> {
        let TaskData::Worker {
            mut destination,
            mut count,
        } = self.task(identity).data
        else {
            unreachable!()
        };
        let Some(packet) = work else {
            return self.mark_waiting();
        };
        destination = if destination == HANDLER_A {
            HANDLER_B
        } else {
            HANDLER_A
        };
        let p = &mut self.packets[packet];
        p.identity = destination;
        p.datum = 0;
        for i in 0..DATA_SIZE {
            count += 1;
            if count > 26 {
                count = 1;
            }
            p.data[i] = 65 + count - 1;
        }
        self.task(identity).data = TaskData::Worker { destination, count };
        self.queue_packet(packet)
    }

    fn schedule(&mut self) {
        self.current_task = self.task_list;
        while let Some(identity) = self.current_task {
            let t = self.task(identity);
            if t.state.is_task_holding_or_waiting() {
                self.current_task = t.link;
            } else {
                self.current_task_identity = t.identity;
                self.current_task = self.run_task(identity);
            }
        }
    }

    // The counts go on from those the scheduler starts with.
    fn start(&mut self) -> bool {
        let (queued, held) = (self.queue_packet_count, self.hold_count);
        self.create_task(
            IDLER,
            0,
            None,
            TaskState::running(),
            TaskData::Idle {
                control: 1,
                count: 10000,
            },
        );

        let mut work_q = self.create_packet(None, WORKER, WORK_PACKET_KIND);
        work_q = self.create_packet(work_q, WORKER, WORK_PACKET_KIND);
        let worker = TaskData::Worker {
            destination: HANDLER_A,
            count: 0,
        };
        self.create_task(
            WORKER,
            1000,
            work_q,
            TaskState::waiting_with_packet(),
            worker,
        );

        work_q = self.create_packet(None, DEVICE_A, DEVICE_PACKET_KIND);
        work_q = self.create_packet(work_q, DEVICE_A, DEVICE_PACKET_KIND);
        work_q = self.create_packet(work_q, DEVICE_A, DEVICE_PACKET_KIND);
        let handler = TaskData::Handler {
            work_in: None,
            device_in: None,
        };
        self.create_task(
            HANDLER_A,
            2000,
            work_q,
            TaskState::waiting_with_packet(),
            handler,
        );

        work_q = self.create_packet(None, DEVICE_B, DEVICE_PACKET_KIND);
        work_q = self.create_packet(work_q, DEVICE_B, DEVICE_PACKET_KIND);
        work_q = self.create_packet(work_q, DEVICE_B, DEVICE_PACKET_KIND);
        let handler = TaskData::Handler {
            work_in: None,
            device_in: None,
        };
        self.create_task(
            HANDLER_B,
            3000,
            work_q,
            TaskState::waiting_with_packet(),
            handler,
        );

        let device = TaskData::Device { pending: None };
        self.create_task(DEVICE_A, 4000, None, TaskState::waiting(), device);
        let device = TaskData::Device { pending: None };
        self.create_task(DEVICE_B, 5000, None, TaskState::waiting(), device);

        self.schedule();

        self.queue_packet_count - queued == 23246 && self.hold_count - held == 9297
    }
}

fn main() {
    let runs: u64 = match std::env::args().nth(1).and_then(|a| a.parse().ok()) {
        Some(n) if n > 0 => n,
        _ => {
            eprintln!("usage: richards RUNS");
            std::process::exit(2);
        }
    };
    let mut verified = true;
    let (mut queued, mut held) = (0, 0);
    for _ in 0..runs {
        let mut scheduler = Scheduler::new(queued, held);
        verified = scheduler.start() && verified;
        queued = scheduler.queue_packet_count;
        held = scheduler.hold_count;
    }
    println!("{}", if verified { "verified" } else { "wrong" });
    println!("packets queued: {queued}");
    println!("tasks held: {held}");
}
