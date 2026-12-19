// Support tickets: follow tickets, and turn down what should not happen to one.
import std;
import os;
import dictionary;

enum Ticket {
    Open,
    Assigned { who: const u8[:] },
    Closed,
}

enum Refusal { None, AlreadyClosed, NotAssigned, AlreadyAssigned }

fn assign(ticket: Ticket, who: const u8[:]) -> Ticket, Refusal {
    match ticket {
        Closed => { return ticket, Refusal.AlreadyClosed; },
        Assigned a => {
            if a.who == who { return ticket, Refusal.AlreadyAssigned; }
            return Ticket.Assigned { who: who }, Refusal.None;
        },
        Open => { return Ticket.Assigned { who: who }, Refusal.None; },
    }
}

fn close(ticket: Ticket) -> Ticket, Refusal {
    match ticket {
        Open => { return ticket, Refusal.NotAssigned; },
        Assigned => { return Ticket.Closed, Refusal.None; },
        Closed => { return ticket, Refusal.AlreadyClosed; },
    }
}

fn main() {
    // The tickets' ids and owners are slices of the input, read whole.
    var text: u8[>..] = [];
    read_stdin(text);
    var tickets = dictionary<const u8[:], Ticket> {};
    var already_closed = 0;
    var not_assigned = 0;
    var already_assigned = 0;
    // A ticket is open until something happens to it.
    fn current(id: const u8[:]) -> Ticket {
        let found = tickets.get(id);
        if found { return found; }
        return Ticket.Open;
    }
    fn record(id: const u8[:], next: Ticket, refusal: Refusal) {
        match refusal {
            None => { tickets.insert(id, next); },
            AlreadyClosed => { already_closed++; },
            NotAssigned => { not_assigned++; },
            AlreadyAssigned => { already_assigned++; },
        }
    }
    each_split(text, '\n') {
        let words = split(it, ' ');
        if words.len == 3 && words[0] == "assign" {
            let next, refusal = assign(current(words[1]), words[2]);
            record(words[1], next, refusal);
        } else if words.len == 2 && words[0] == "close" {
            let next, refusal = close(current(words[1]));
            record(words[1], next, refusal);
        }
    };
    var closed = 0;
    tickets.each() { id, ticket => match ticket { Closed => { closed++; }, _ => {} } };
    print(tickets.count - closed, " assigned, ", closed, " closed");
    print("turned down: ", already_closed, " already closed, ", not_assigned, " not assigned, ", already_assigned, " already assigned");
}
