// Support tickets: follow tickets, and turn down what should not happen to one.

use std::collections::HashMap;
use std::io;

enum Ticket {
    Open,
    Assigned(String),
    Closed,
}

enum Refusal {
    AlreadyClosed,
    NotAssigned,
    AlreadyAssigned,
}

impl Ticket {
    fn assign(&self, who: &str) -> Result<Ticket, Refusal> {
        match self {
            Ticket::Closed => Err(Refusal::AlreadyClosed),
            Ticket::Assigned(owner) if owner == who => Err(Refusal::AlreadyAssigned),
            _ => Ok(Ticket::Assigned(who.to_string())),
        }
    }

    fn close(&self) -> Result<Ticket, Refusal> {
        match self {
            Ticket::Open => Err(Refusal::NotAssigned),
            Ticket::Assigned(_) => Ok(Ticket::Closed),
            Ticket::Closed => Err(Refusal::AlreadyClosed),
        }
    }
}

fn main() -> io::Result<()> {
    let mut tickets: HashMap<String, Ticket> = HashMap::new();
    let (mut already_closed, mut not_assigned, mut already_assigned) = (0, 0, 0);
    for event in io::stdin().lines() {
        let event = event?;
        let words: Vec<&str> = event.split(' ').collect();
        // A ticket is open until something happens to it.
        let ticket = |id: &str| tickets.get(id).unwrap_or(&Ticket::Open);
        let (id, next) = match words[..] {
            ["assign", id, who] => (id, ticket(id).assign(who)),
            ["close", id] => (id, ticket(id).close()),
            _ => continue,
        };
        match next {
            Ok(ticket) => {
                tickets.insert(id.to_string(), ticket);
            }
            Err(Refusal::AlreadyClosed) => already_closed += 1,
            Err(Refusal::NotAssigned) => not_assigned += 1,
            Err(Refusal::AlreadyAssigned) => already_assigned += 1,
        }
    }
    let closed = tickets
        .values()
        .filter(|ticket| matches!(ticket, Ticket::Closed))
        .count();
    println!("{} assigned, {closed} closed", tickets.len() - closed);
    println!(
        "turned down: {already_closed} already closed, {not_assigned} not assigned, {already_assigned} already assigned"
    );
    Ok(())
}
