// Access log: find the pages that a web server sent the most for.
package main

import (
	"bufio"
	"cmp"
	"errors"
	"fmt"
	"log"
	"os"
	"slices"
	"strconv"
	"strings"
)

type Request struct {
	path   string
	status int
	bytes  uint64
}

var errMalformed = errors.New("malformed line")

// parse reads a line such as
// `203.0.113.7 - - [06/Dec/2026:10:15:32 +0000] "GET / HTTP/1.1" 200 512`.
func parse(line string) (Request, error) {
	parts := strings.Split(line, `"`)
	if len(parts) != 3 {
		return Request{}, errMalformed
	}
	request := strings.Split(parts[1], " ")
	result := strings.Split(strings.TrimSpace(parts[2]), " ")
	if len(request) != 3 || len(result) != 2 {
		return Request{}, errMalformed
	}
	status, err := strconv.Atoi(result[0])
	if err != nil {
		return Request{}, err
	}
	var bytes uint64
	if result[1] != "-" {
		bytes, err = strconv.ParseUint(result[1], 10, 64)
		if err != nil {
			return Request{}, err
		}
	}
	return Request{request[1], status, bytes}, nil
}

type Page struct {
	path            string
	requests, bytes uint64
}

func main() {
	pages := make(map[string]*Page)
	var failed, unreadable int
	lines := bufio.NewScanner(os.Stdin)
	for lines.Scan() {
		request, err := parse(lines.Text())
		if err != nil {
			unreadable++
			continue
		}
		if request.status >= 500 {
			failed++
		}
		page := pages[request.path]
		if page == nil {
			page = &Page{path: request.path}
			pages[request.path] = page
		}
		page.requests++
		page.bytes += request.bytes
	}
	if err := lines.Err(); err != nil {
		log.Fatal(err)
	}

	fmt.Printf("%d pages, %d errors, %d unreadable lines\n", len(pages), failed, unreadable)
	busiest := make([]*Page, 0, len(pages))
	for _, page := range pages {
		busiest = append(busiest, page)
	}
	slices.SortFunc(busiest, func(a, b *Page) int {
		return cmp.Or(cmp.Compare(b.bytes, a.bytes), cmp.Compare(a.path, b.path))
	})
	for _, page := range busiest[:min(10, len(busiest))] {
		fmt.Printf("%d\t%d\t%s\n", page.bytes, page.requests, page.path)
	}
}
