// Group by: one function that groups anything, used on purchases twice.
package main

import (
	"bufio"
	"cmp"
	"fmt"
	"log"
	"maps"
	"os"
	"slices"
	"strconv"
	"strings"
)

func groupBy[T any, K comparable](items []T, key func(T) K) map[K][]T {
	groups := make(map[K][]T)
	for _, item := range items {
		k := key(item)
		groups[k] = append(groups[k], item)
	}
	return groups
}

type Purchase struct {
	customer, item string
	cents          int
}

func parse(line string) (Purchase, error) {
	words := strings.Split(line, " ")
	if len(words) != 3 {
		return Purchase{}, fmt.Errorf("malformed purchase: %s", line)
	}
	cents, err := strconv.Atoi(words[2])
	return Purchase{words[0], words[1], cents}, err
}

func total(purchases []Purchase) int {
	cents := 0
	for _, purchase := range purchases {
		cents += purchase.cents
	}
	return cents
}

func main() {
	var purchases []Purchase
	lines := bufio.NewScanner(os.Stdin)
	for lines.Scan() {
		purchase, err := parse(lines.Text())
		if err != nil {
			log.Fatal(err)
		}
		purchases = append(purchases, purchase)
	}
	if err := lines.Err(); err != nil {
		log.Fatal(err)
	}

	spending := make(map[string]int)
	for customer, bought := range groupBy(purchases, func(p Purchase) string { return p.customer }) {
		spending[customer] = total(bought)
	}
	customers := slices.SortedFunc(maps.Keys(spending), func(a, b string) int {
		return cmp.Or(cmp.Compare(spending[b], spending[a]), cmp.Compare(a, b))
	})
	for _, customer := range customers[:min(3, len(customers))] {
		fmt.Printf("%s spent %d\n", customer, spending[customer])
	}

	lengths := groupBy(purchases, func(p Purchase) int { return len(p.item) })
	for _, length := range slices.Sorted(maps.Keys(lengths)) {
		fmt.Printf("%d items of %d letters\n", len(lengths[length]), length)
	}
}
