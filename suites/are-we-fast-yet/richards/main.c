// Richards: an operating system's scheduler, simulated, run N times over.
// A C translation of Are We Fast Yet's benchmarks/C++/src/richards.h (Mario
// Wolczko's terms, see AWFY's LICENSE.md), changed to take its number of runs
// as an argument, to print its counts, and to leave out its tracing. Each
// run's counts go on from the last run's.
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

enum { IDLER, WORKER, HANDLER_A, HANDLER_B, DEVICE_A, DEVICE_B, NUM_TYPES };
enum { DEVICE_PACKET_KIND, WORK_PACKET_KIND };
enum { DATA_SIZE = 4, MAX_PACKETS = 8 };

typedef struct Packet {
    struct Packet *link;
    int32_t identity;
    int32_t kind;
    int32_t datum;
    int32_t data[DATA_SIZE];
} Packet;

typedef struct {
    bool packet_pending;
    bool task_waiting;
    bool task_holding;
} TaskState;

typedef struct Scheduler Scheduler;
typedef struct TaskControlBlock TaskControlBlock;
typedef TaskControlBlock *(*TaskFn)(Scheduler *s, Packet *work, void *data);

struct TaskControlBlock {
    TaskState state;
    TaskControlBlock *link;
    int32_t identity;
    int32_t priority;
    Packet *input;
    TaskFn fn;
    void *data;
};

typedef struct {
    Packet *pending;
} DeviceTaskDataRecord;

typedef struct {
    Packet *work_in;
    Packet *device_in;
} HandlerTaskDataRecord;

typedef struct {
    int32_t control;
    int32_t count;
} IdleTaskDataRecord;

typedef struct {
    int32_t destination;
    int32_t count;
} WorkerTaskDataRecord;

struct Scheduler {
    TaskControlBlock *task_list;
    TaskControlBlock *current_task;
    int32_t current_task_identity;
    TaskControlBlock *task_table[NUM_TYPES];
    int64_t queue_packet_count;
    int64_t hold_count;
    Packet *packets[MAX_PACKETS];
    int32_t packet_count;
};

static TaskState running(void) { return (TaskState){false, false, false}; }
static TaskState waiting(void) { return (TaskState){false, true, false}; }
static TaskState waiting_with_packet(void) { return (TaskState){true, true, false}; }

static bool is_task_holding_or_waiting(const TaskState *t) {
    return t->task_holding || (!t->packet_pending && t->task_waiting);
}

static bool is_waiting_with_packet(const TaskState *t) {
    return t->packet_pending && t->task_waiting && !t->task_holding;
}

static Packet *append(Packet *packet, Packet *queue_head) {
    packet->link = NULL;
    if (queue_head == NULL) return packet;
    Packet *mouse = queue_head;
    Packet *link;
    while ((link = mouse->link) != NULL) mouse = link;
    mouse->link = packet;
    return queue_head;
}

static TaskControlBlock *add_input_and_check_priority(TaskControlBlock *t, Packet *packet,
                                                      TaskControlBlock *old_task) {
    if (t->input == NULL) {
        t->input = packet;
        t->state.packet_pending = true;
        if (t->priority > old_task->priority) return t;
    } else {
        t->input = append(packet, t->input);
    }
    return old_task;
}

static TaskControlBlock *run_task(Scheduler *s, TaskControlBlock *t) {
    Packet *message = NULL;
    if (is_waiting_with_packet(&t->state)) {
        message = t->input;
        t->input = message->link;
        if (t->input == NULL) {
            t->state = running();
        } else {
            t->state = (TaskState){true, false, false};
        }
    }
    return t->fn(s, message, t->data);
}

static TaskControlBlock *find_task(Scheduler *s, int32_t identity) {
    TaskControlBlock *t = s->task_table[identity];
    if (t == NULL) {
        fprintf(stderr, "findTask failed\n");
        exit(1);
    }
    return t;
}

static TaskControlBlock *hold_self(Scheduler *s) {
    s->hold_count += 1;
    s->current_task->state.task_holding = true;
    return s->current_task->link;
}

static TaskControlBlock *queue_packet(Scheduler *s, Packet *packet) {
    TaskControlBlock *t = find_task(s, packet->identity);
    s->queue_packet_count += 1;
    packet->link = NULL;
    packet->identity = s->current_task_identity;
    return add_input_and_check_priority(t, packet, s->current_task);
}

static TaskControlBlock *release(Scheduler *s, int32_t identity) {
    TaskControlBlock *t = find_task(s, identity);
    t->state.task_holding = false;
    if (t->priority > s->current_task->priority) return t;
    return s->current_task;
}

static TaskControlBlock *mark_waiting(Scheduler *s) {
    s->current_task->state.task_waiting = true;
    return s->current_task;
}

static TaskControlBlock *device_fn(Scheduler *s, Packet *work, void *data) {
    DeviceTaskDataRecord *d = data;
    if (work == NULL) {
        work = d->pending;
        if (work == NULL) return mark_waiting(s);
        d->pending = NULL;
        return queue_packet(s, work);
    }
    d->pending = work;
    return hold_self(s);
}

static TaskControlBlock *handler_fn(Scheduler *s, Packet *work, void *data) {
    HandlerTaskDataRecord *d = data;
    if (work != NULL) {
        if (work->kind == WORK_PACKET_KIND) {
            d->work_in = append(work, d->work_in);
        } else {
            d->device_in = append(work, d->device_in);
        }
    }
    Packet *work_packet = d->work_in;
    if (work_packet == NULL) return mark_waiting(s);
    int32_t count = work_packet->datum;
    if (count >= DATA_SIZE) {
        d->work_in = work_packet->link;
        return queue_packet(s, work_packet);
    }
    Packet *device_packet = d->device_in;
    if (device_packet == NULL) return mark_waiting(s);
    d->device_in = device_packet->link;
    device_packet->datum = work_packet->data[count];
    work_packet->datum = count + 1;
    return queue_packet(s, device_packet);
}

static TaskControlBlock *idler_fn(Scheduler *s, Packet *work, void *data) {
    (void)work;
    IdleTaskDataRecord *d = data;
    d->count -= 1;
    if (d->count == 0) return hold_self(s);
    if ((d->control & 1) == 0) {
        d->control = d->control / 2;
        return release(s, DEVICE_A);
    }
    d->control = (d->control / 2) ^ 53256;
    return release(s, DEVICE_B);
}

static TaskControlBlock *worker_fn(Scheduler *s, Packet *work, void *data) {
    WorkerTaskDataRecord *d = data;
    if (work == NULL) return mark_waiting(s);
    d->destination = d->destination == HANDLER_A ? HANDLER_B : HANDLER_A;
    work->identity = d->destination;
    work->datum = 0;
    for (int32_t i = 0; i < DATA_SIZE; i++) {
        d->count += 1;
        if (d->count > 26) d->count = 1;
        work->data[i] = 65 + d->count - 1;
    }
    return queue_packet(s, work);
}

static void create_task(Scheduler *s, int32_t identity, int32_t priority, Packet *work,
                        TaskState state, TaskFn fn, void *data) {
    TaskControlBlock *t = malloc(sizeof *t);
    *t = (TaskControlBlock){state, s->task_list, identity, priority, work, fn, data};
    s->task_list = t;
    s->task_table[identity] = t;
}

static void create_device(Scheduler *s, int32_t identity, int32_t priority, Packet *work,
                          TaskState state) {
    DeviceTaskDataRecord *d = malloc(sizeof *d);
    *d = (DeviceTaskDataRecord){NULL};
    create_task(s, identity, priority, work, state, device_fn, d);
}

static void create_handler(Scheduler *s, int32_t identity, int32_t priority, Packet *work,
                           TaskState state) {
    HandlerTaskDataRecord *d = malloc(sizeof *d);
    *d = (HandlerTaskDataRecord){NULL, NULL};
    create_task(s, identity, priority, work, state, handler_fn, d);
}

static void create_idler(Scheduler *s, int32_t identity, int32_t priority, Packet *work,
                         TaskState state) {
    IdleTaskDataRecord *d = malloc(sizeof *d);
    *d = (IdleTaskDataRecord){1, 10000};
    create_task(s, identity, priority, work, state, idler_fn, d);
}

static void create_worker(Scheduler *s, int32_t identity, int32_t priority, Packet *work,
                          TaskState state) {
    WorkerTaskDataRecord *d = malloc(sizeof *d);
    *d = (WorkerTaskDataRecord){HANDLER_A, 0};
    create_task(s, identity, priority, work, state, worker_fn, d);
}

static Packet *create_packet(Scheduler *s, Packet *link, int32_t identity, int32_t kind) {
    Packet *p = malloc(sizeof *p);
    *p = (Packet){.link = link, .identity = identity, .kind = kind};
    s->packets[s->packet_count++] = p;
    return p;
}

static void schedule(Scheduler *s) {
    s->current_task = s->task_list;
    while (s->current_task != NULL) {
        if (is_task_holding_or_waiting(&s->current_task->state)) {
            s->current_task = s->current_task->link;
        } else {
            s->current_task_identity = s->current_task->identity;
            s->current_task = run_task(s, s->current_task);
        }
    }
}

// The counts go on from those the scheduler starts with.
static bool start(Scheduler *s) {
    int64_t queued = s->queue_packet_count, held = s->hold_count;
    Packet *work_q = NULL;
    create_idler(s, IDLER, 0, NULL, running());

    work_q = create_packet(s, NULL, WORKER, WORK_PACKET_KIND);
    work_q = create_packet(s, work_q, WORKER, WORK_PACKET_KIND);
    create_worker(s, WORKER, 1000, work_q, waiting_with_packet());

    work_q = create_packet(s, NULL, DEVICE_A, DEVICE_PACKET_KIND);
    work_q = create_packet(s, work_q, DEVICE_A, DEVICE_PACKET_KIND);
    work_q = create_packet(s, work_q, DEVICE_A, DEVICE_PACKET_KIND);
    create_handler(s, HANDLER_A, 2000, work_q, waiting_with_packet());

    work_q = create_packet(s, NULL, DEVICE_B, DEVICE_PACKET_KIND);
    work_q = create_packet(s, work_q, DEVICE_B, DEVICE_PACKET_KIND);
    work_q = create_packet(s, work_q, DEVICE_B, DEVICE_PACKET_KIND);
    create_handler(s, HANDLER_B, 3000, work_q, waiting_with_packet());

    create_device(s, DEVICE_A, 4000, NULL, waiting());
    create_device(s, DEVICE_B, 5000, NULL, waiting());

    schedule(s);

    return s->queue_packet_count - queued == 23246 && s->hold_count - held == 9297;
}

static void destroy(Scheduler *s) {
    TaskControlBlock *t = s->task_list;
    while (t != NULL) {
        TaskControlBlock *next = t->link;
        free(t->data);
        free(t);
        t = next;
    }
    for (int32_t i = 0; i < s->packet_count; i++) free(s->packets[i]);
}

int main(int argc, char **argv) {
    char *end;
    long runs = argc > 1 ? strtol(argv[1], &end, 10) : 0;
    if (runs <= 0 || *end != '\0') {
        fprintf(stderr, "usage: richards RUNS\n");
        return 2;
    }
    bool verified = true;
    int64_t queued = 0, held = 0;
    for (long i = 0; i < runs; i++) {
        Scheduler s = {.queue_packet_count = queued, .hold_count = held};
        verified = start(&s) && verified;
        queued = s.queue_packet_count;
        held = s.hold_count;
        destroy(&s);
    }
    printf("%s\n", verified ? "verified" : "wrong");
    printf("packets queued: %lld\n", (long long)queued);
    printf("tasks held: %lld\n", (long long)held);
    return 0;
}
