// Support tickets: follow tickets, and turn down what should not happen to one.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef enum { DONE, ALREADY_CLOSED, NOT_ASSIGNED, ALREADY_ASSIGNED } Outcome;

typedef struct {
    char *id; // NULL in an empty slot
    enum { OPEN, ASSIGNED, CLOSED } state;
    char who[16]; // whom it is assigned to, if it is
} Ticket;

static Outcome assign(Ticket *ticket, const char *who) {
    if (ticket->state == CLOSED) return ALREADY_CLOSED;
    if (ticket->state == ASSIGNED && !strcmp(ticket->who, who)) return ALREADY_ASSIGNED;
    ticket->state = ASSIGNED;
    strcpy(ticket->who, who);
    return DONE;
}

static Outcome close_ticket(Ticket *ticket) {
    if (ticket->state == OPEN) return NOT_ASSIGNED;
    if (ticket->state == CLOSED) return ALREADY_CLOSED;
    ticket->state = CLOSED;
    return DONE;
}

// C has no hash map, so the tickets are kept in one of the program's own:
// open addressing with linear probing, doubled when half full.
static Ticket *tickets;
static size_t capacity, count;

static uint64_t hash(const char *key) {
    uint64_t h = 14695981039346656037u;
    for (; *key; key++) h = (h ^ (unsigned char)*key) * 1099511628211u;
    return h;
}

static Ticket *slot(Ticket *slots, size_t capacity, const char *id) {
    size_t at = hash(id) & (capacity - 1);
    while (slots[at].id && strcmp(slots[at].id, id)) at = (at + 1) & (capacity - 1);
    return &slots[at];
}

static void grow(void) {
    size_t larger = capacity ? capacity * 2 : 64;
    Ticket *slots = calloc(larger, sizeof *slots);
    for (size_t i = 0; i < capacity; i++)
        if (tickets[i].id) *slot(slots, larger, tickets[i].id) = tickets[i];
    free(tickets);
    tickets = slots;
    capacity = larger;
}

// A ticket is open until something happens to it.
static Ticket *find(const char *id) {
    if (2 * (count + 1) > capacity) grow();
    Ticket *ticket = slot(tickets, capacity, id);
    if (!ticket->id) {
        *ticket = (Ticket){.id = strdup(id), .state = OPEN};
        count++;
    }
    return ticket;
}

int main(void) {
    size_t outcomes[4] = {0}, states[3] = {0};
    char action[8], id[16], who[16];
    while (scanf("%7s %15s", action, id) == 2) {
        if (!strcmp(action, "assign") && scanf("%15s", who) == 1) outcomes[assign(find(id), who)]++;
        else if (!strcmp(action, "close")) outcomes[close_ticket(find(id))]++;
    }
    for (size_t i = 0; i < capacity; i++) {
        if (!tickets[i].id) continue;
        states[tickets[i].state]++;
        free(tickets[i].id);
    }
    free(tickets);
    printf("%zu assigned, %zu closed\n", states[ASSIGNED], states[CLOSED]);
    printf("turned down: %zu already closed, %zu not assigned, %zu already assigned\n",
           outcomes[ALREADY_CLOSED], outcomes[NOT_ASSIGNED], outcomes[ALREADY_ASSIGNED]);
}
