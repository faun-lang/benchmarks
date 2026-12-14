// Shopping cart: change a cart, save it, and go back to what was saved.
package main

import (
	"bufio"
	"fmt"
	"log"
	"os"
	"slices"
	"strconv"
	"strings"
)

type Item struct {
	name     string
	quantity int
}

type Cart []Item

func (c *Cart) add(name string, quantity int) {
	for i := range *c {
		if (*c)[i].name == name {
			(*c)[i].quantity += quantity
			return
		}
	}
	*c = append(*c, Item{name, quantity})
}

func (c *Cart) remove(name string) {
	*c = slices.DeleteFunc(*c, func(item Item) bool { return item.name == name })
}

func (c Cart) String() string {
	if len(c) == 0 {
		return "nothing"
	}
	var items []string
	for _, item := range c {
		items = append(items, fmt.Sprintf("%s %d", item.name, item.quantity))
	}
	return strings.Join(items, ", ")
}

func main() {
	var cart Cart
	var saved []Cart
	lines := bufio.NewScanner(os.Stdin)
	for lines.Scan() {
		words := strings.Split(lines.Text(), " ")
		switch {
		case words[0] == "add" && len(words) == 3:
			quantity, err := strconv.Atoi(words[2])
			if err != nil {
				log.Fatal(err)
			}
			cart.add(words[1], quantity)
		case words[0] == "remove" && len(words) == 2:
			cart.remove(words[1])
		case words[0] == "save":
			saved = append(saved, slices.Clone(cart))
		case words[0] == "undo" && len(saved) > 0:
			cart = saved[len(saved)-1]
			saved = saved[:len(saved)-1]
		}
	}
	if err := lines.Err(); err != nil {
		log.Fatal(err)
	}
	fmt.Println("in the cart:", cart)
	var last Cart
	if len(saved) > 0 {
		last = saved[len(saved)-1]
	}
	fmt.Println("last saved:", last)
}
