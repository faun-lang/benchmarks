// Merge sort: sort a linked list of random numbers by merging sorted halves.
import std;
import os;

struct Node { value: u32, next: Node? }

fn merge(left_list: Node?, right_list: Node?) -> Node? {
    var left = left_list;
    var right = right_list;
    var head: Node? = null;
    var last: Node? = null;
    while left && right {
        var smaller: Node? = null;
        if left.value <= right.value { smaller .= left; left .= left.next; } else { smaller .= right; right .= right.next; }
        if last { last.next .= smaller; } else { head .= smaller; }
        last .= smaller;
    }
    let rest: Node? = if left { left } else { right };
    if last { last.next .= rest; } else { head .= rest; }
    return head;
}

recursive fn sort(list: Node?, length: i64) -> Node? {
    if length < 2 { return list; }
    var last = list;
    for i in 1..length / 2 { if last { last .= last.next; } }
    guard last else { return list; }
    let right = last.next;
    last.next .= null;
    return merge(sort(list, length / 2), sort(right, length - length / 2));
}

fn main() {
    let length, ok = parse_int(args()[1]);
    guard ok else { abort("usage: merge-sort LENGTH"); }
    // The nodes live in one array, which outlives every link between them.
    var nodes: Node[>..] = [];
    var list: Node? = null;
    var random: u32 = 1;
    for i in length {
        random = random * 22695477 + 1;
        list .= nodes.push(Node { value: random, next: list });
    }
    list .= sort(list, length);
    var smallest: u32 = 0;
    var middle: u32 = 0;
    var largest: u32 = 0;
    if list { smallest = list.value; }
    var i = 0;
    while list {
        if i == length / 2 { middle = list.value; }
        largest = list.value;
        list .= list.next;
        i++;
    }
    print(smallest, " ", middle, " ", largest);
}
