// Dead links: follow every address of a site through its redirects, to a page or to nothing.
package main

import (
	"bufio"
	"fmt"
	"log"
	"os"
	"strings"
)

func main() {
	site := map[string]string{}
	lines := bufio.NewScanner(os.Stdin)
	for lines.Scan() {
		if address, target, found := strings.Cut(lines.Text(), " "); found {
			site[address] = target
		}
	}
	if err := lines.Err(); err != nil {
		log.Fatal(err)
	}

	var pages, dead, redirects, longest int
	for _, target := range site {
		followed, found := 0, true
		for found && target != "-" {
			followed++
			target, found = site[target]
		}
		if found {
			pages++
		} else {
			dead++
		}
		redirects += followed
		longest = max(longest, followed)
	}
	fmt.Printf("addresses %d\npages reached %d\ndead %d\n", len(site), pages, dead)
	fmt.Printf("redirects followed %d\nlongest %d\n", redirects, longest)
}
