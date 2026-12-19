// Support tickets: follow tickets, and turn down what should not happen to one.
package main

import (
	"bufio"
	"errors"
	"fmt"
	"log"
	"os"
	"strings"
)

type State int

const (
	Open State = iota
	Assigned
	Closed
)

type Ticket struct {
	state State
	who   string // whom it is assigned to, if it is
}

var (
	errAlreadyClosed   = errors.New("already closed")
	errNotAssigned     = errors.New("not assigned")
	errAlreadyAssigned = errors.New("already assigned")
)

func (t Ticket) assign(who string) (Ticket, error) {
	switch {
	case t.state == Closed:
		return t, errAlreadyClosed
	case t.state == Assigned && t.who == who:
		return t, errAlreadyAssigned
	}
	return Ticket{Assigned, who}, nil
}

func (t Ticket) close() (Ticket, error) {
	switch t.state {
	case Open:
		return t, errNotAssigned
	case Closed:
		return t, errAlreadyClosed
	}
	return Ticket{state: Closed}, nil
}

func main() {
	// A ticket is open until something happens to it, as a zero Ticket is.
	tickets := make(map[string]Ticket)
	refusals := make(map[error]int)
	events := bufio.NewScanner(os.Stdin)
	for events.Scan() {
		words := strings.Split(events.Text(), " ")
		var ticket Ticket
		var err error
		switch {
		case words[0] == "assign" && len(words) == 3:
			ticket, err = tickets[words[1]].assign(words[2])
		case words[0] == "close" && len(words) == 2:
			ticket, err = tickets[words[1]].close()
		default:
			continue
		}
		if err != nil {
			refusals[err]++
		} else {
			tickets[words[1]] = ticket
		}
	}
	if err := events.Err(); err != nil {
		log.Fatal(err)
	}
	closed := 0
	for _, ticket := range tickets {
		if ticket.state == Closed {
			closed++
		}
	}
	fmt.Printf("%d assigned, %d closed\n", len(tickets)-closed, closed)
	fmt.Printf("turned down: %d already closed, %d not assigned, %d already assigned\n",
		refusals[errAlreadyClosed], refusals[errNotAssigned], refusals[errAlreadyAssigned])
}
