// Support tickets: follow tickets, and turn down what shouldn't happen to one.
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include <khash.h>

typedef struct {
    enum { OPEN, ASSIGNED, CLOSED } state;
    char who[16]; // whoever it is assigned to or was closed by, unless open
} Ticket;

typedef enum { MOVED, ALREADY_CLOSED, NOT_ASSIGNED } Outcome;

KHASH_MAP_INIT_STR(tickets, Ticket)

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

// The ticket of an id, open until something happens to it.
static Ticket *find(khash_t(tickets) *tickets, const char *id) {
    int absent;
    khiter_t at = kh_put(tickets, tickets, id, &absent);
    if (absent) {
        kh_key(tickets, at) = strdup(id);
        kh_value(tickets, at) = (Ticket){.state = OPEN};
    }
    return &kh_value(tickets, at);
}

int main(void) {
    khash_t(tickets) *tickets = kh_init(tickets);
    size_t outcomes[3] = {0}, states[3] = {0}, capacity = 0;
    char *event = NULL, id[16], who[16];
    while (getline(&event, &capacity, stdin) != -1) {
        if (sscanf(event, "assign %15s %15s", id, who) == 2)
            outcomes[assign(find(tickets, id), who)]++;
        else if (sscanf(event, "close %15s", id) == 1)
            outcomes[close_ticket(find(tickets, id))]++;
    }
    free(event);
    for (khiter_t at = kh_begin(tickets); at != kh_end(tickets); at++) {
        if (!kh_exist(tickets, at)) continue;
        states[kh_value(tickets, at).state]++;
        free((char *)kh_key(tickets, at));
    }
    kh_destroy(tickets, tickets);
    printf("%zu assigned, %zu closed\n", states[ASSIGNED], states[CLOSED]);
    printf("turned down: %zu already closed, %zu not assigned\n", outcomes[ALREADY_CLOSED],
           outcomes[NOT_ASSIGNED]);
    return 0;
}
