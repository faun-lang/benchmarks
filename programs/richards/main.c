// Richards: simulate an operating system's scheduler passing packets between tasks.
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>

// A task's identity is also its priority: a higher one runs first.
enum { IDLER, WORKER, HANDLER_A, HANDLER_B, DEVICE_A, DEVICE_B, TASKS };

typedef struct Packet {
    struct Packet *next;
    int task; // the task it is sent to, and once queued, the task that sent it
    bool is_work;
    int datum;
    char data[4];
} Packet;

typedef struct {
    bool waiting, holding;
    Packet *input;
    // What each kind of task keeps between its runs.
    int control, count;                // the idler
    int destination;                   // the worker, with count
    Packet *work_queue, *device_queue; // a handler
    Packet *pending;                   // a device
} Task;

static Task tasks[TASKS];
static int current;
static long queued, held;

static Packet *append(Packet *queue, Packet *packet) {
    packet->next = NULL;
    if (!queue) return packet;
    Packet *last = queue;
    while (last->next) last = last->next;
    last->next = packet;
    return queue;
}

static int wait(void) {
    tasks[current].waiting = true;
    return current;
}

static int hold(void) {
    held++;
    tasks[current].holding = true;
    return current - 1;
}

static int release(int task) {
    tasks[task].holding = false;
    return task > current ? task : current;
}

// A task sent a packet runs next if it had none queued and comes first.
static int send(Packet *packet) {
    int task = packet->task;
    queued++;
    packet->task = current;
    bool had_none = !tasks[task].input;
    tasks[task].input = append(tasks[task].input, packet);
    return had_none && task > current ? task : current;
}

static int idler(Task *t) {
    if (--t->count == 0) return hold();
    if (t->control % 2 == 0) {
        t->control /= 2;
        return release(DEVICE_A);
    }
    t->control = t->control / 2 ^ 53256;
    return release(DEVICE_B);
}

// Fills a work packet with the next four letters and sends it to the other handler.
static int worker(Task *t, Packet *work) {
    if (!work) return wait();
    t->destination = t->destination == HANDLER_A ? HANDLER_B : HANDLER_A;
    work->task = t->destination;
    work->datum = 0;
    for (int i = 0; i < 4; i++) {
        t->count = t->count % 26 + 1;
        work->data[i] = 'A' + t->count - 1;
    }
    return send(work);
}

// Gives a device packet the next letter of the first work packet and sends it
// on, and sends a work packet with no letters left back to the worker.
static int handler(Task *t, Packet *packet) {
    if (packet) {
        if (packet->is_work)
            t->work_queue = append(t->work_queue, packet);
        else
            t->device_queue = append(t->device_queue, packet);
    }
    Packet *work = t->work_queue;
    if (!work) return wait();
    if (work->datum == 4) {
        t->work_queue = work->next;
        return send(work);
    }
    Packet *device = t->device_queue;
    if (!device) return wait();
    t->device_queue = device->next;
    device->datum = work->data[work->datum++];
    return send(device);
}

// Keeps a packet until the idler releases the device, then sends it back.
static int device(Task *t, Packet *packet) {
    if (packet) {
        t->pending = packet;
        return hold();
    }
    if (!t->pending) return wait();
    packet = t->pending;
    t->pending = NULL;
    return send(packet);
}

static int run(int task) {
    Task *t = &tasks[task];
    Packet *packet = NULL;
    if (t->waiting && t->input) {
        packet = t->input;
        t->input = packet->next;
        t->waiting = false;
    }
    current = task;
    switch (task) {
    case IDLER: return idler(t);
    case WORKER: return worker(t, packet);
    case HANDLER_A:
    case HANDLER_B: return handler(t, packet);
    default: return device(t, packet);
    }
}

static Packet *packets(int count, int task, bool is_work) {
    Packet *queue = NULL;
    for (int i = 0; i < count; i++) {
        Packet *packet = calloc(1, sizeof *packet);
        packet->task = task;
        packet->is_work = is_work;
        queue = append(queue, packet);
    }
    return queue;
}

int main(int argc, char **argv) {
    tasks[IDLER] = (Task){.control = 1, .count = argc > 1 ? atoi(argv[1]) : 10000};
    tasks[WORKER] = (Task){.waiting = true, .input = packets(2, WORKER, true), .destination = HANDLER_A};
    tasks[HANDLER_A] = (Task){.waiting = true, .input = packets(3, DEVICE_A, false)};
    tasks[HANDLER_B] = (Task){.waiting = true, .input = packets(3, DEVICE_B, false)};
    tasks[DEVICE_A] = (Task){.waiting = true};
    tasks[DEVICE_B] = (Task){.waiting = true};

    int task = DEVICE_B;
    while (task >= 0) {
        Task *t = &tasks[task];
        if (t->holding || (t->waiting && !t->input))
            task--;
        else
            task = run(task);
    }
    printf("%ld %ld\n", queued, held);
}
