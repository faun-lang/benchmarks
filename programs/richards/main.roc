# Schedule six tasks that exchange work and device packets.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import pf.Stdout

main! = |args| {
	n = U64.from_str(args.first()?.to_str_try()?)?
	var $tasks = [
		task(Idle(n, 1), []),
		task(Worker(2, 0), List.repeat(packet(1, True), 2)),
		task(Handler([], []), List.repeat(packet(4, False), 3)),
		task(Handler([], []), List.repeat(packet(5, False), 3)),
		task(Device(None), []),
		task(Device(None), []),
	]
	$tasks = $tasks.update(0, |t| { ..t, waiting: False })?
	var $current = 5.U64
	var $sent = 0.U64
	var $held = 0.U64
	while True {
		i = $current
		t = $tasks.get(i)?
		if t.holding or (t.waiting and t.input.is_empty()) {
			if i == 0 {
				break
			}
			$current = i - 1
		} else {
			(input, message) = match (t.waiting, t.input) {
				(True, [p, .. as rest]) => (rest, Some(p))
				_ => (t.input, None)
			}
			(kind, action) = run(t.kind, message)
			$tasks = $tasks.set(i, { kind, input, waiting: action == Wait, holding: action == Hold })?
			match action {
				Wait => {}
				Hold => {
					$held = $held + 1
					if i == 0 {
						break
					}
					$current = i - 1
				}
				Release(id) => {
					$tasks = $tasks.update(id, |other| { ..other, holding: False })?
					$current = i.max(id)
				}
				Send(p) => {
					$sent = $sent + 1
					target = $tasks.get(p.task)?
					if target.input.is_empty() {
						$current = i.max(p.task)
					}
					queue = target.input.append({ ..p, task: i })
					$tasks = $tasks.set(p.task, { ..target, input: queue })?
				}
			}
		}
	}
	Stdout.line!("${$sent.to_str()} ${$held.to_str()}")
}

Packet : { task : U64, work : Bool, datum : U64, data : List(U64) }

Message : [None, Some(Packet)]

Kind : [Idle(U64, U64), Worker(U64, U64), Handler(List(Packet), List(Packet)), Device(Message)]

Action : [Wait, Hold, Release(U64), Send(Packet)]

packet = |id, work| { task: id, work, datum: 0.U64, data: [] }

task = |kind, input| { kind, input, waiting: True, holding: False }

run : Kind, Message -> (Kind, Action)
run = |kind, message| match kind {
	Idle(left, control) => if left == 1 {
		(Idle(0, control), Hold)
	} else if control % 2 == 0 {
		(Idle(left - 1, control // 2), Release(4))
	} else {
		(Idle(left - 1, (control // 2).bitwise_xor(53256)), Release(5))
	}
	Worker(last, count) => match message {
		None => (kind, Wait)
		Some(p) => {
			id = if last == 2 {
				3
			} else {
				2
			}
			letters = [0.U64, 1, 2, 3].map(|k| 65 + (count + k) % 26)
			(Worker(id, (count + 4) % 26), Send({ ..p, task: id, datum: 0, data: letters }))
		}
	}
	Handler(work, devices) => {
		(jobs, requests) = match message {
			None => (work, devices)
			Some(p) => if p.work {
				(work.append(p), devices)
			} else {
				(work, devices.append(p))
			}
		}
		match (jobs, requests) {
			([{ datum: 4, .. } as done, .. as rest], _) => (Handler(rest, requests), Send(done))
			([job, .. as rest], [device, .. as more]) => {
				letter = job.data.get(job.datum).ok_or(0)
				pending = rest.prepend({ ..job, datum: job.datum + 1 })
				(Handler(pending, more), Send({ ..device, datum: letter }))
			}
			_ => (Handler(jobs, requests), Wait)
		}
	}
	Device(pending) => match (message, pending) {
		(Some(_), _) => (Device(message), Hold)
		(None, Some(p)) => (Device(None), Send(p))
		_ => (kind, Wait)
	}
}
