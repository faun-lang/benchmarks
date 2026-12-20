// Richards: simulate an operating system's scheduler passing packets between tasks.

// A task's identity is also its priority: a higher one runs first.
const IDLER: usize = 0;
const WORKER: usize = 1;
const HANDLER_A: usize = 2;
const HANDLER_B: usize = 3;
const DEVICE_A: usize = 4;
const DEVICE_B: usize = 5;

struct Packet {
    next: Queue,
    // The task it is sent to, and once queued, the task that sent it.
    task: usize,
    is_work: bool,
    datum: usize,
    data: [u8; 4],
}

type Queue = Option<Box<Packet>>;

fn append(queue: &mut Queue, mut packet: Box<Packet>) {
    packet.next = None;
    let mut last = queue;
    while let Some(p) = last {
        last = &mut p.next;
    }
    *last = Some(packet);
}

fn pop(queue: &mut Queue) -> Queue {
    let mut packet = queue.take()?;
    *queue = packet.next.take();
    Some(packet)
}

fn packets(count: usize, task: usize, is_work: bool) -> Queue {
    let mut queue = None;
    for _ in 0..count {
        append(
            &mut queue,
            Box::new(Packet {
                next: None,
                task,
                is_work,
                datum: 0,
                data: [0; 4],
            }),
        );
    }
    queue
}

#[derive(Default)]
struct Task {
    waiting: bool,
    holding: bool,
    input: Queue,
}

#[derive(Default)]
struct Handler {
    work: Queue,
    devices: Queue,
}

// Each task's state, and what each kind of task keeps between its runs.
#[derive(Default)]
struct Scheduler {
    tasks: [Task; 6],
    current: usize,
    queued: u64,
    held: u64,
    control: u32,
    count: u64,
    destination: usize,
    letter: u8,
    handlers: [Handler; 2],
    pending: [Queue; 2],
}

impl Scheduler {
    fn wait(&mut self) -> Option<usize> {
        self.tasks[self.current].waiting = true;
        Some(self.current)
    }

    fn hold(&mut self) -> Option<usize> {
        self.held += 1;
        self.tasks[self.current].holding = true;
        self.current.checked_sub(1)
    }

    fn release(&mut self, task: usize) -> Option<usize> {
        self.tasks[task].holding = false;
        Some(task.max(self.current))
    }

    // A task sent a packet runs next if it had none queued and comes first.
    fn send(&mut self, mut packet: Box<Packet>) -> Option<usize> {
        let task = packet.task;
        self.queued += 1;
        packet.task = self.current;
        let had_none = self.tasks[task].input.is_none();
        append(&mut self.tasks[task].input, packet);
        Some(if had_none {
            task.max(self.current)
        } else {
            self.current
        })
    }

    fn idler(&mut self) -> Option<usize> {
        self.count -= 1;
        if self.count == 0 {
            return self.hold();
        }
        if self.control % 2 == 0 {
            self.control /= 2;
            return self.release(DEVICE_A);
        }
        self.control = self.control / 2 ^ 53256;
        self.release(DEVICE_B)
    }

    // Fills a work packet with the next four letters and sends it to the other handler.
    fn worker(&mut self, work: Queue) -> Option<usize> {
        let Some(mut work) = work else {
            return self.wait();
        };
        self.destination = if self.destination == HANDLER_A {
            HANDLER_B
        } else {
            HANDLER_A
        };
        work.task = self.destination;
        work.datum = 0;
        for letter in &mut work.data {
            self.letter = self.letter % 26 + 1;
            *letter = b'A' + self.letter - 1;
        }
        self.send(work)
    }

    // Gives a device packet the next letter of the first work packet and sends
    // it on, and sends a work packet with no letters left back to the worker.
    fn handler(&mut self, packet: Queue) -> Option<usize> {
        let handler = &mut self.handlers[self.current - HANDLER_A];
        if let Some(packet) = packet {
            let queue = if packet.is_work {
                &mut handler.work
            } else {
                &mut handler.devices
            };
            append(queue, packet);
        }
        let Some(work) = handler.work.as_mut() else {
            return self.wait();
        };
        if work.datum == 4 {
            let work = pop(&mut handler.work).unwrap();
            return self.send(work);
        }
        let Some(mut device) = pop(&mut handler.devices) else {
            return self.wait();
        };
        device.datum = work.data[work.datum] as usize;
        work.datum += 1;
        self.send(device)
    }

    // Keeps a packet until the idler releases the device, then sends it back.
    fn device(&mut self, packet: Queue) -> Option<usize> {
        let pending = &mut self.pending[self.current - DEVICE_A];
        if packet.is_some() {
            *pending = packet;
            return self.hold();
        }
        match pending.take() {
            Some(packet) => self.send(packet),
            None => self.wait(),
        }
    }

    fn run(&mut self, task: usize) -> Option<usize> {
        let t = &mut self.tasks[task];
        let mut packet = None;
        if t.waiting && t.input.is_some() {
            packet = pop(&mut t.input);
            t.waiting = false;
        }
        self.current = task;
        match task {
            IDLER => self.idler(),
            WORKER => self.worker(packet),
            HANDLER_A | HANDLER_B => self.handler(packet),
            _ => self.device(packet),
        }
    }
}

fn main() {
    let count = std::env::args()
        .nth(1)
        .and_then(|arg| arg.parse().ok())
        .unwrap_or(10000);
    let mut scheduler = Scheduler {
        control: 1,
        count,
        destination: HANDLER_A,
        ..Default::default()
    };
    scheduler.tasks[WORKER] = Task {
        waiting: true,
        holding: false,
        input: packets(2, WORKER, true),
    };
    scheduler.tasks[HANDLER_A] = Task {
        waiting: true,
        holding: false,
        input: packets(3, DEVICE_A, false),
    };
    scheduler.tasks[HANDLER_B] = Task {
        waiting: true,
        holding: false,
        input: packets(3, DEVICE_B, false),
    };
    scheduler.tasks[DEVICE_A].waiting = true;
    scheduler.tasks[DEVICE_B].waiting = true;

    let mut task = Some(DEVICE_B);
    while let Some(t) = task {
        let Task {
            waiting,
            holding,
            input,
        } = &scheduler.tasks[t];
        task = if *holding || (*waiting && input.is_none()) {
            t.checked_sub(1)
        } else {
            scheduler.run(t)
        };
    }
    println!("{} {}", scheduler.queued, scheduler.held);
}
