// Support tickets: follow tickets, and turn down what shouldn't happen to one.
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
	who   string // whoever it is assigned to or was closed by, unless open
}

var (
	errAlreadyClosed = errors.New("already closed")
	errNotAssigned   = errors.New("not assigned")
)

func (t Ticket) assign(who string) (Ticket, error) {
	if t.state == Closed {
		return t, errAlreadyClosed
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
	return Ticket{Closed, t.who}, nil
}

func main() {
	// A ticket is open until something happens to it, as a zero Ticket is.
	tickets := make(map[string]Ticket)
	var alreadyClosed, notAssigned, closed int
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
		switch {
		case errors.Is(err, errAlreadyClosed):
			alreadyClosed++
		case errors.Is(err, errNotAssigned):
			notAssigned++
		default:
			tickets[words[1]] = ticket
		}
	}
	if err := events.Err(); err != nil {
		log.Fatal(err)
	}
	for _, ticket := range tickets {
		if ticket.state == Closed {
			closed++
		}
	}
	fmt.Printf("%d assigned, %d closed\n", len(tickets)-closed, closed)
	fmt.Printf("turned down: %d already closed, %d not assigned\n", alreadyClosed, notAssigned)
}
