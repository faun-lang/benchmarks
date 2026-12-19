// Support tickets: follow tickets, and turn down what shouldn't happen to one.
import std;
import os;
import dictionary;

// Names are slices of the input, which is read whole.
enum Ticket {
    Open,
    Assigned { who: const u8[:] },
    Closed { who: const u8[:] },
}

enum Refusal { None, AlreadyClosed, NotAssigned }

fn assign(t: Ticket, who: const u8[:]) -> Ticket, Refusal {
    match t {
        Closed => { return t, Refusal.AlreadyClosed; },
        _ => { return Ticket.Assigned { who: who }, Refusal.None; },
    }
}

fn close(t: Ticket) -> Ticket, Refusal {
    match t {
        Open => { return t, Refusal.NotAssigned; },
        Assigned a => { return Ticket.Closed { who: a.who }, Refusal.None; },
        Closed => { return t, Refusal.AlreadyClosed; },
    }
}

fn main() {
    var text: u8[>..] = [];
    read_stdin(text);
    var tickets = dictionary<const u8[:], Ticket> {};
    var already_closed = 0;
    var not_assigned = 0;
    // A ticket is open until something happens to it.
    fn current(id: const u8[:]) -> Ticket {
        let found = tickets.get(id);
        if found { return found; }
        return Ticket.Open;
    }
    fn record(id: const u8[:], moved: Ticket, refusal: Refusal) {
        match refusal {
            None => { tickets.insert(id, moved); },
            AlreadyClosed => { already_closed++; },
            NotAssigned => { not_assigned++; },
        }
    }
    each_split(text, '\n') {
        let words = split(it, ' ');
        if words.len == 3 && words[0] == "assign" {
            let moved, refusal = assign(current(words[1]), words[2]);
            record(words[1], moved, refusal);
        } else if words.len == 2 && words[0] == "close" {
            let moved, refusal = close(current(words[1]));
            record(words[1], moved, refusal);
        }
    };
    var closed = 0;
    tickets.each() { id, t => match t { Closed => { closed++; }, _ => {} } };
    print(tickets.count - closed, " assigned, ", closed, " closed");
    print("turned down: ", already_closed, " already closed, ", not_assigned, " not assigned");
}
