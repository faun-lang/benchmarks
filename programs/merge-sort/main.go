// Merge sort: sort a linked list of random numbers by merging sorted halves.
package main

import (
	"fmt"
	"os"
	"strconv"
)

type node struct {
	value uint32
	next  *node
}

func merge(left, right *node) *node {
	var head *node
	tail := &head
	for left != nil && right != nil {
		if left.value <= right.value {
			*tail = left
			left = left.next
		} else {
			*tail = right
			right = right.next
		}
		tail = &(*tail).next
	}
	if left != nil {
		*tail = left
	} else {
		*tail = right
	}
	return head
}

func sort(list *node, length int) *node {
	if length < 2 {
		return list
	}
	last := list
	for i := 1; i < length/2; i++ {
		last = last.next
	}
	right := last.next
	last.next = nil
	return merge(sort(list, length/2), sort(right, length-length/2))
}

func main() {
	length, _ := strconv.Atoi(os.Args[1])
	var list *node
	random := uint32(1)
	for i := 0; i < length; i++ {
		random = random*22695477 + 1
		list = &node{random, list}
	}
	list = sort(list, length)
	smallest, middle, largest := list.value, uint32(0), uint32(0)
	for i := 0; list != nil; i, list = i+1, list.next {
		if i == length/2 {
			middle = list.value
		}
		largest = list.value
	}
	fmt.Println(smallest, middle, largest)
}
