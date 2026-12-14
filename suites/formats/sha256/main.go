// SHA-256: hash standard input a piece at a time, and print the digest in hex.
package main

import (
	"bufio"
	"crypto/sha256"
	"fmt"
	"io"
	"log"
	"os"
)

func main() {
	hash := sha256.New()
	if _, err := io.Copy(hash, bufio.NewReaderSize(os.Stdin, 65536)); err != nil {
		log.Fatal(err)
	}
	fmt.Printf("%x\n", hash.Sum(nil))
}
