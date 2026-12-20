// Richards: simulate an operating system's scheduler passing packets between tasks.
#include <algorithm>
#include <array>
#include <cstdint>
#include <memory>
#include <print>
#include <string>
#include <utility>

// A task's identity is also its priority: a higher one runs first.
enum { idler, worker, handler_a, handler_b, device_a, device_b, task_count };

struct Packet;
using Queue = std::unique_ptr<Packet>;

struct Packet {
    Queue next;
    int task; // the task it is sent to, and once queued, the task that sent it
    bool is_work;
    int datum = 0;
    std::array<char, 4> data{};
};

void append(Queue& queue, Queue packet) {
    packet->next = nullptr;
    Queue* last = &queue;
    while (*last) last = &(*last)->next;
    *last = std::move(packet);
}

Queue pop(Queue& queue) {
    Queue packet = std::move(queue);
    if (packet) queue = std::move(packet->next);
    return packet;
}

Queue packets(int count, int task, bool is_work) {
    Queue queue;
    for (int i = 0; i < count; i++) append(queue, std::make_unique<Packet>(nullptr, task, is_work));
    return queue;
}

struct Task {
    bool waiting = false, holding = false;
    Queue input{};
    // What each kind of task keeps between its runs.
    int control = 0, count = 0;         // the idler
    int destination = 0;                // the worker, with count
    Queue work_queue{}, device_queue{}; // a handler
    Queue pending{};                    // a device
};

class Scheduler {
    int current = 0;

    int wait() {
        tasks[current].waiting = true;
        return current;
    }

    int hold() {
        held++;
        tasks[current].holding = true;
        return current - 1;
    }

    int release(int task) {
        tasks[task].holding = false;
        return std::max(task, current);
    }

    // A task sent a packet runs next if it had none queued and comes first.
    int send(Queue packet) {
        int task = std::exchange(packet->task, current);
        queued++;
        bool had_none = !tasks[task].input;
        append(tasks[task].input, std::move(packet));
        return had_none && task > current ? task : current;
    }

    int idle(Task& t) {
        if (--t.count == 0) return hold();
        if (t.control % 2 == 0) {
            t.control /= 2;
            return release(device_a);
        }
        t.control = t.control / 2 ^ 53256;
        return release(device_b);
    }

    // Fills a work packet with the next four letters and sends it to the other handler.
    int work(Task& t, Queue packet) {
        if (!packet) return wait();
        t.destination = t.destination == handler_a ? handler_b : handler_a;
        packet->task = t.destination;
        packet->datum = 0;
        for (char& letter : packet->data) {
            t.count = t.count % 26 + 1;
            letter = 'A' + t.count - 1;
        }
        return send(std::move(packet));
    }

    // Gives a device packet the next letter of the first work packet and sends
    // it on, and sends a work packet with no letters left back to the worker.
    int handle(Task& t, Queue packet) {
        if (packet) {
            Queue& queue = packet->is_work ? t.work_queue : t.device_queue;
            append(queue, std::move(packet));
        }
        Packet* work = t.work_queue.get();
        if (!work) return wait();
        if (work->datum == 4) return send(pop(t.work_queue));
        Queue device = pop(t.device_queue);
        if (!device) return wait();
        device->datum = work->data[work->datum++];
        return send(std::move(device));
    }

    // Keeps a packet until the idler releases the device, then sends it back.
    int drive(Task& t, Queue packet) {
        if (packet) {
            t.pending = std::move(packet);
            return hold();
        }
        if (!t.pending) return wait();
        return send(std::move(t.pending));
    }

    int run(int task) {
        Task& t = tasks[task];
        Queue packet;
        if (t.waiting && t.input) {
            packet = pop(t.input);
            t.waiting = false;
        }
        current = task;
        switch (task) {
        case idler: return idle(t);
        case worker: return work(t, std::move(packet));
        case handler_a:
        case handler_b: return handle(t, std::move(packet));
        default: return drive(t, std::move(packet));
        }
    }

public:
    std::array<Task, task_count> tasks;
    std::uint64_t queued = 0, held = 0;

    void schedule() {
        for (int task = device_b; task >= 0;) {
            Task& t = tasks[task];
            if (t.holding || (t.waiting && !t.input))
                task--;
            else
                task = run(task);
        }
    }
};

int main(int argc, char** argv) {
    Scheduler scheduler;
    auto& tasks = scheduler.tasks;
    tasks[idler].control = 1;
    tasks[idler].count = argc > 1 ? std::stoi(argv[1]) : 10000;
    tasks[worker] = {.waiting = true, .input = packets(2, worker, true), .destination = handler_a};
    tasks[handler_a] = {.waiting = true, .input = packets(3, device_a, false)};
    tasks[handler_b] = {.waiting = true, .input = packets(3, device_b, false)};
    tasks[device_a].waiting = true;
    tasks[device_b].waiting = true;
    scheduler.schedule();
    std::println("{} {}", scheduler.queued, scheduler.held);
}
