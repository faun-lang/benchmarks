// Respond: build a response to each request, write it out as JSON, and drop both.
package main

import (
	"fmt"
	"os"
	"strconv"
)

const (
	nameChars = "abcdefghijklmnopqrstuvwxyz\"\\"
	skuChars  = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
)

type item struct {
	sku             string
	quantity, price uint64
}

type response struct {
	id    uint64
	user  string
	items []item
}

// SplitMix64.
type random uint64

func (r *random) next() uint64 {
	*r += 0x9e3779b97f4a7c15
	z := uint64(*r)
	z = (z ^ z>>30) * 0xbf58476d1ce4e5b9
	z = (z ^ z>>27) * 0x94d049bb133111eb
	return z ^ z>>31
}

func (r *random) below(n uint64) uint64 {
	return r.next() % n
}

func (r *random) text(chars string, length uint64) string {
	b := make([]byte, length)
	for i := range b {
		b[i] = chars[r.below(uint64(len(chars)))]
	}
	return string(b)
}

func (r *random) request() *response {
	resp := &response{id: r.below(1000000)}
	resp.user = r.text(nameChars, 3+r.below(8))
	resp.items = make([]item, 1+r.below(8))
	for i := range resp.items {
		resp.items[i] = item{
			sku:      r.text(skuChars, 4+r.below(5)),
			quantity: 1 + r.below(5),
			price:    100 + r.below(99900),
		}
	}
	return resp
}

func appendQuoted(b []byte, text string) []byte {
	b = append(b, '"')
	for i := range len(text) {
		if text[i] == '"' || text[i] == '\\' {
			b = append(b, '\\')
		}
		b = append(b, text[i])
	}
	return append(b, '"')
}

func (resp *response) json() []byte {
	b := strconv.AppendUint([]byte(`{"id":`), resp.id, 10)
	b = append(b, `,"user":`...)
	b = appendQuoted(b, resp.user)
	b = append(b, `,"items":[`...)
	var total uint64
	for i, it := range resp.items {
		if i > 0 {
			b = append(b, ',')
		}
		b = append(b, `{"sku":`...)
		b = appendQuoted(b, it.sku)
		b = append(b, `,"qty":`...)
		b = strconv.AppendUint(b, it.quantity, 10)
		b = append(b, `,"price":`...)
		b = strconv.AppendUint(b, it.price, 10)
		b = append(b, '}')
		total += it.quantity * it.price
	}
	b = append(b, `],"total":`...)
	b = strconv.AppendUint(b, total, 10)
	return append(b, '}')
}

func main() {
	requests, _ := strconv.Atoi(os.Args[1])
	var r random
	var bytes int
	var hash uint64 = 0xcbf29ce484222325
	for range requests {
		json := r.request().json()
		bytes += len(json)
		// FNV-1a.
		for _, c := range json {
			hash = (hash ^ uint64(c)) * 0x100000001b3
		}
	}
	fmt.Println(bytes)
	fmt.Println(hash)
}
