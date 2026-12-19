// Support tickets: follow tickets, and turn down what shouldn't happen to one.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct {
    enum { OPEN, ASSIGNED, CLOSED } state;
    char who[16]; // whoever it is assigned to or was closed by, unless open
} Ticket;

typedef enum { MOVED, ALREADY_CLOSED, NOT_ASSIGNED } Outcome;

typedef struct {
    char *id; // NULL in an empty slot
    Ticket ticket;
} Slot;

// C has no hash map, so the tickets are kept in one of the program's own:
// open addressing with linear probing, by FNV-1a, doubled when half full.
typedef struct {
    Slot *slots;
    size_t capacity, size;
} Tickets;

static Outcome assign(Ticket *ticket, const char *who) {
    if (ticket->state == CLOSED) return ALREADY_CLOSED;
    ticket->state = ASSIGNED;
    snprintf(ticket->who, sizeof ticket->who, "%s", who);
    return MOVED;
}

static Outcome close_ticket(Ticket *ticket) {
    if (ticket->state == OPEN) return NOT_ASSIGNED;
    if (ticket->state == CLOSED) return ALREADY_CLOSED;
    ticket->state = CLOSED;
    return MOVED;
}

static uint64_t hash(const char *key) {
    uint64_t h = 14695981039346656037u;
    for (; *key; key++) h = (h ^ (unsigned char)*key) * 1099511628211u;
    return h;
}

// The slot that holds `id`, or the empty one where it would go.
static Slot *slot(Slot *slots, size_t capacity, const char *id) {
    size_t at = hash(id) & (capacity - 1);
    while (slots[at].id && strcmp(slots[at].id, id)) at = (at + 1) & (capacity - 1);
    return &slots[at];
}

static void grow(Tickets *tickets) {
    size_t capacity = tickets->capacity ? tickets->capacity * 2 : 64;
    Slot *slots = calloc(capacity, sizeof *slots);
    for (size_t i = 0; i < tickets->capacity; i++)
        if (tickets->slots[i].id) *slot(slots, capacity, tickets->slots[i].id) = tickets->slots[i];
    free(tickets->slots);
    tickets->slots = slots;
    tickets->capacity = capacity;
}

// The ticket of an id, open until something happens to it.
static Ticket *find(Tickets *tickets, const char *id) {
    if (2 * (tickets->size + 1) > tickets->capacity) grow(tickets);
    Slot *found = slot(tickets->slots, tickets->capacity, id);
    if (!found->id) {
        *found = (Slot){.id = strdup(id), .ticket = {.state = OPEN}};
        tickets->size++;
    }
    return &found->ticket;
}

int main(void) {
    Tickets tickets = {0};
    size_t outcomes[3] = {0}, states[3] = {0}, capacity = 0;
    char *event = NULL, id[16], who[16];
    while (getline(&event, &capacity, stdin) != -1) {
        if (sscanf(event, "assign %15s %15s", id, who) == 2)
            outcomes[assign(find(&tickets, id), who)]++;
        else if (sscanf(event, "close %15s", id) == 1)
            outcomes[close_ticket(find(&tickets, id))]++;
    }
    free(event);
    for (size_t i = 0; i < tickets.capacity; i++) {
        if (!tickets.slots[i].id) continue;
        states[tickets.slots[i].ticket.state]++;
        free(tickets.slots[i].id);
    }
    free(tickets.slots);
    printf("%zu assigned, %zu closed\n", states[ASSIGNED], states[CLOSED]);
    printf("turned down: %zu already closed, %zu not assigned\n", outcomes[ALREADY_CLOSED],
           outcomes[NOT_ASSIGNED]);
    return 0;
}
