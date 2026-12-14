// JSON: parse a document from standard input, and count what it holds.
package main

import (
	"bufio"
	"encoding/json"
	"fmt"
	"log"
	"os"
	"strings"
)

// How many values, the sum of the integers, and the bytes of the strings,
// member names included.
type Tally struct {
	values, ints, strings int64
}

func (t *Tally) add(value any) {
	t.values++
	switch v := value.(type) {
	case json.Number:
		if !strings.ContainsAny(string(v), ".eE") {
			n, err := v.Int64()
			if err != nil {
				log.Fatal(err)
			}
			t.ints += n
		}
	case string:
		t.strings += int64(len(v))
	case []any:
		for _, element := range v {
			t.add(element)
		}
	case map[string]any:
		for name, member := range v {
			t.strings += int64(len(name))
			t.add(member)
		}
	}
}

func main() {
	decoder := json.NewDecoder(bufio.NewReader(os.Stdin))
	// Numbers as they are written, so an integer is told from a float.
	decoder.UseNumber()
	var document any
	if err := decoder.Decode(&document); err != nil {
		log.Fatal(err)
	}
	var tally Tally
	tally.add(document)
	fmt.Printf("values %d ints %d strings %d\n", tally.values, tally.ints, tally.strings)
}
