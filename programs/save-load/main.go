// Save and load: change players at random, save them all as text, and load them back.
package main

import (
	"fmt"
	"log"
	"os"
	"strconv"
	"strings"
)

var itemNames = [16]string{
	"sword", "shield", "bow", "arrow", "potion", "scroll", "ring", "amulet",
	"helmet", "boots", "gloves", "cloak", "lantern", "rope", "map", "key",
}

type Player struct {
	name              string
	level, gold, x, y int
	items             []string
}

type Random uint64

func (r *Random) Next() uint64 {
	*r += 0x9e3779b97f4a7c15
	z := uint64(*r)
	z = (z ^ z>>30) * 0xbf58476d1ce4e5b9
	z = (z ^ z>>27) * 0x94d049bb133111eb
	return z ^ z>>31
}

func (r *Random) Below(n int) int {
	return int(r.Next() % uint64(n))
}

func change(players []Player, random *Random) {
	p := &players[random.Below(len(players))]
	switch random.Below(5) {
	case 0:
		p.x += random.Below(21) - 10
		p.y += random.Below(21) - 10
	case 1:
		p.gold += random.Below(1000) - 400
	case 2:
		p.items = append(p.items, itemNames[random.Below(16)])
	case 3:
		if len(p.items) > 0 {
			p.items = p.items[1:]
		}
	case 4:
		p.level++
	}
}

func save(players []Player) string {
	var text strings.Builder
	for _, p := range players {
		fmt.Fprintf(&text, "%s %d %d %d %d %s\n", p.name, p.level, p.gold, p.x, p.y, strings.Join(p.items, ","))
	}
	return text.String()
}

func parse(line string) (Player, error) {
	fields := strings.Split(line, " ")
	if len(fields) != 6 {
		return Player{}, fmt.Errorf("malformed player: %s", line)
	}
	var numbers [4]int
	for i, field := range fields[1:5] {
		number, err := strconv.Atoi(field)
		if err != nil {
			return Player{}, err
		}
		numbers[i] = number
	}
	var items []string
	if fields[5] != "" {
		items = strings.Split(fields[5], ",")
	}
	return Player{fields[0], numbers[0], numbers[1], numbers[2], numbers[3], items}, nil
}

func load(text string) []Player {
	var players []Player
	for line := range strings.Lines(text) {
		player, err := parse(strings.TrimSuffix(line, "\n"))
		if err != nil {
			log.Fatal(err)
		}
		players = append(players, player)
	}
	return players
}

func main() {
	n, err := strconv.Atoi(os.Args[1])
	if err != nil {
		log.Fatal(err)
	}
	var random Random
	players := make([]Player, n)
	for i := range players {
		name := make([]byte, 3+random.Below(8))
		for j := range name {
			name[j] = byte('a' + random.Below(26))
		}
		players[i] = Player{name: string(name), level: 1, gold: 100}
	}

	text := save(players)
	for range 20 {
		players = load(text)
		for range n {
			change(players, &random)
		}
		text = save(players)
	}

	hash := uint64(14695981039346656037)
	for i := range len(text) {
		hash = (hash ^ uint64(text[i])) * 1099511628211
	}
	fmt.Printf("bytes %d\nhash %d\n", len(text), hash)
}
