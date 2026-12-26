# Apply ticket events and count each reason for rejection.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout
import pf.Stdin

main! = |_| {
	var $tickets = Dict.empty()
	var $closed = 0.U64
	var $unassigned = 0.U64
	var $same = 0.U64
	for! event in Stdin.lines() {
		(id, action) = match event?.split_on(" ") {
			["assign", key, name] => (key, Assign(name))
			["close", key] => (key, Close)
			_ => {
				return Err(Malformed)
			}
		}
		match change($tickets.get(id).ok_or(Open), action) {
			Ok(ticket) => {
				$tickets = $tickets.insert(id, ticket)
			}
			Err(AlreadyClosed) => {
				$closed = $closed + 1
			}
			Err(NotAssigned) => {
				$unassigned = $unassigned + 1
			}
			Err(AlreadyAssigned) => {
				$same = $same + 1
			}
		}
	}
	closed = $tickets.values().count_if(|ticket| ticket == Closed)
	Stdout.line!("${($tickets.len() - closed).to_str()} assigned, ${closed.to_str()} closed")?
	Stdout.line!("turned down: ${$closed.to_str()} already closed, ${$unassigned.to_str()} not assigned, ${$same.to_str()} already assigned")
}

Ticket : [Open, Assigned(Str), Closed]

change : Ticket, [Close, Assign(Str)] -> Try(Ticket, [AlreadyClosed, NotAssigned, AlreadyAssigned])
change = |ticket, action| match (ticket, action) {
	(Closed, _) => Err(AlreadyClosed)
	(Open, Close) => Err(NotAssigned)
	(Assigned(_), Close) => Ok(Closed)
	(Assigned(old), Assign(name)) => if old == name {
		Err(AlreadyAssigned)
	} else {
		Ok(Assigned(name))
	}
	(Open, Assign(name)) => Ok(Assigned(name))
}
