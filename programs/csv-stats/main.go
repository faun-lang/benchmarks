// CSV stats: print the mean and standard deviation of each column of weather readings.
package main

import (
	"bufio"
	"fmt"
	"log"
	"math"
	"os"
	"strconv"
	"strings"
)

func main() {
	lines := bufio.NewScanner(os.Stdin)
	if !lines.Scan() {
		log.Fatal("no header")
	}
	names := strings.Split(lines.Text(), ",")[2:]
	columns := make([][]float64, len(names))
	for lines.Scan() {
		fields := strings.Split(lines.Text(), ",")[2:]
		for i, field := range fields {
			if field == "" {
				continue
			}
			value, err := strconv.ParseFloat(field, 64)
			if err != nil {
				log.Fatal(err)
			}
			columns[i] = append(columns[i], value)
		}
	}
	if err := lines.Err(); err != nil {
		log.Fatal(err)
	}

	for i, name := range names {
		values := columns[i]
		count := float64(len(values))
		sum := 0.0
		for _, value := range values {
			sum += value
		}
		mean := sum / count
		squares := 0.0
		for _, value := range values {
			squares += float64((value - mean) * (value - mean))
		}
		fmt.Printf("%s mean %.3f sd %.3f of %d\n", name, mean, math.Sqrt(squares/count), len(values))
	}
}
