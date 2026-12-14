// Support tickets: follow tickets, and turn down what shouldn't happen to one.

use std::collections::HashMap;
use std::io;

#[derive(Clone)]
enum Ticket {
    Open,
    Assigned(String),
    Closed(#[allow(dead_code)] String),
}

enum Refusal {
    AlreadyClosed,
    NotAssigned,
}

impl Ticket {
    fn assign(self, who: &str) -> Result<Ticket, Refusal> {
        match self {
            Ticket::Closed(_) => Err(Refusal::AlreadyClosed),
            Ticket::Open | Ticket::Assigned(_) => Ok(Ticket::Assigned(who.to_string())),
        }
    }

    fn close(self) -> Result<Ticket, Refusal> {
        match self {
            Ticket::Open => Err(Refusal::NotAssigned),
            Ticket::Assigned(who) => Ok(Ticket::Closed(who)),
            Ticket::Closed(_) => Err(Refusal::AlreadyClosed),
        }
    }
}

fn main() -> io::Result<()> {
    let mut tickets: HashMap<String, Ticket> = HashMap::new();
    let (mut already_closed, mut not_assigned) = (0, 0);
    for event in io::stdin().lines() {
        let event = event?;
        let words: Vec<&str> = event.split(' ').collect();
        // A ticket is open until something happens to it.
        let ticket = |id: &str| tickets.get(id).cloned().unwrap_or(Ticket::Open);
        let (id, moved) = match words[..] {
            ["assign", id, who] => (id, ticket(id).assign(who)),
            ["close", id] => (id, ticket(id).close()),
            _ => continue,
        };
        match moved {
            Ok(ticket) => {
                tickets.insert(id.to_string(), ticket);
            }
            Err(Refusal::AlreadyClosed) => already_closed += 1,
            Err(Refusal::NotAssigned) => not_assigned += 1,
        }
    }
    let closed = tickets
        .values()
        .filter(|ticket| matches!(ticket, Ticket::Closed(_)))
        .count();
    println!("{} assigned, {closed} closed", tickets.len() - closed);
    println!("turned down: {already_closed} already closed, {not_assigned} not assigned");
    Ok(())
}
