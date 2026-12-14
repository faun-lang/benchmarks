// Havlak: finds the loops of a small control flow graph 1500 times, then those
// of a graph of 5213 blocks N + 1 times.
// A Go translation of Are We Fast Yet's benchmarks/C++/src/havlak.h
// (Apache-2.0, Google's loop recognition benchmark as AWFY adapted it), changed
// to take as its size how many times the large graph's loops are found again,
// where AWFY fixes that at 50 and varies the small graph's 1500, and to print
// what it found. Sets are slices searched before each addition, and AWFY's
// IdentityDictionary is written out for blocks.
// Each search found again numbers its loops on from the last one's.
package main

import (
	"fmt"
	"math"
	"os"
	"strconv"
)

type BasicBlock struct {
	inEdges  []*BasicBlock
	outEdges []*BasicBlock
	name     int
}

// AWFY's IdentityDictionary from blocks to numbers: chained buckets, hashed by
// the block's name, that double when they hold more entries than buckets.
type Entry struct {
	hash  uint32
	key   *BasicBlock
	value int
	next  *Entry
}

type Dictionary struct {
	buckets []*Entry
	size    int
}

func newDictionary() *Dictionary {
	return &Dictionary{buckets: make([]*Entry, 16)}
}

func hashOf(key *BasicBlock) uint32 {
	h := uint32(key.name)
	return h ^ (h >> 16)
}

func (d *Dictionary) at(key *BasicBlock) (int, bool) {
	h := hashOf(key)
	for e := d.buckets[h&uint32(len(d.buckets)-1)]; e != nil; e = e.next {
		if e.hash == h && e.key == key {
			return e.value, true
		}
	}
	return 0, false
}

func (d *Dictionary) atPut(key *BasicBlock, value int) {
	h := hashOf(key)
	slot := &d.buckets[h&uint32(len(d.buckets)-1)]
	for *slot != nil {
		if (*slot).hash == h && (*slot).key == key {
			(*slot).value = value
			return
		}
		slot = &(*slot).next
	}
	*slot = &Entry{h, key, value, nil}
	d.size++
	if d.size > len(d.buckets) {
		d.resize()
	}
}

func (d *Dictionary) resize() {
	old := d.buckets
	oldCapacity := uint32(len(old))
	d.buckets = make([]*Entry, 2*len(old))
	for i, e := range old {
		var loHead, loTail, hiHead, hiTail *Entry
		for ; e != nil; e = e.next {
			if e.hash&oldCapacity == 0 {
				if loTail == nil {
					loHead = e
				} else {
					loTail.next = e
				}
				loTail = e
			} else {
				if hiTail == nil {
					hiHead = e
				} else {
					hiTail.next = e
				}
				hiTail = e
			}
		}
		if loTail != nil {
			loTail.next = nil
			d.buckets[i] = loHead
		}
		if hiTail != nil {
			hiTail.next = nil
			d.buckets[uint32(i)+oldCapacity] = hiHead
		}
	}
}

type ControlFlowGraph struct {
	basicBlockMap []*BasicBlock
	startNode     *BasicBlock
	edgeCount     int
}

func (cfg *ControlFlowGraph) createNode(name int) *BasicBlock {
	for len(cfg.basicBlockMap) <= name {
		cfg.basicBlockMap = append(cfg.basicBlockMap, nil)
	}
	node := cfg.basicBlockMap[name]
	if node == nil {
		node = &BasicBlock{make([]*BasicBlock, 0, 2), make([]*BasicBlock, 0, 2), name}
		cfg.basicBlockMap[name] = node
	}
	if len(cfg.basicBlockMap) == 1 {
		cfg.startNode = node
	}
	return node
}

func (cfg *ControlFlowGraph) addEdge(fromName, toName int) {
	from := cfg.createNode(fromName)
	to := cfg.createNode(toName)
	from.outEdges = append(from.outEdges, to)
	to.inEdges = append(to.inEdges, from)
	cfg.edgeCount++
}

func contains[T comparable](set []T, e T) bool {
	for _, x := range set {
		if x == e {
			return true
		}
	}
	return false
}

func setAdd[T comparable](set []T, e T) []T {
	if contains(set, e) {
		return set
	}
	return append(set, e)
}

type SimpleLoop struct {
	basicBlocks  []*BasicBlock
	children     []*SimpleLoop
	parent       *SimpleLoop
	header       *BasicBlock
	isReducible  bool
	isRoot       bool
	nestingLevel int
	counter      int
	depthLevel   int
}

func newSimpleLoop(bb *BasicBlock, isReducible bool) *SimpleLoop {
	loop := &SimpleLoop{header: bb, isReducible: isReducible}
	if bb != nil {
		loop.basicBlocks = append(loop.basicBlocks, bb)
	}
	return loop
}

func (l *SimpleLoop) setParent(parent *SimpleLoop) {
	l.parent = parent
	parent.children = setAdd(parent.children, l)
}

func (l *SimpleLoop) setNestingLevel(level int) {
	l.nestingLevel = level
	if level == 0 {
		l.isRoot = true
	}
}

type LoopStructureGraph struct {
	root        *SimpleLoop
	loops       []*SimpleLoop
	loopCounter int
}

// The loops are numbered from loopCounter on.
func newLoopStructureGraph(loopCounter int) *LoopStructureGraph {
	lsg := &LoopStructureGraph{root: newSimpleLoop(nil, true), loopCounter: loopCounter}
	lsg.root.setNestingLevel(0)
	lsg.root.counter = lsg.loopCounter
	lsg.loopCounter++
	lsg.loops = append(lsg.loops, lsg.root)
	return lsg
}

func (lsg *LoopStructureGraph) createNewLoop(bb *BasicBlock, isReducible bool) *SimpleLoop {
	loop := newSimpleLoop(bb, isReducible)
	loop.counter = lsg.loopCounter
	lsg.loopCounter++
	lsg.loops = append(lsg.loops, loop)
	return loop
}

func (lsg *LoopStructureGraph) calculateNestingLevel() {
	for _, loop := range lsg.loops {
		if !loop.isRoot && loop.parent == nil {
			loop.setParent(lsg.root)
		}
	}
	calculateNestingLevelRec(lsg.root, 0)
}

func calculateNestingLevelRec(loop *SimpleLoop, depth int) {
	loop.depthLevel = depth
	for _, child := range loop.children {
		calculateNestingLevelRec(child, depth+1)
		loop.setNestingLevel(max(loop.nestingLevel, 1+child.nestingLevel))
	}
}

type UnionFindNode struct {
	parent    *UnionFindNode
	bb        *BasicBlock
	loop      *SimpleLoop
	dfsNumber int
}

func (u *UnionFindNode) initNode(bb *BasicBlock, dfsNumber int) {
	u.parent = u
	u.bb = bb
	u.dfsNumber = dfsNumber
	u.loop = nil
}

// The node's set, with every node passed on the way made to point at it.
func (u *UnionFindNode) findSet() *UnionFindNode {
	var nodeList []*UnionFindNode
	node := u
	for node != node.parent {
		if node.parent != node.parent.parent {
			nodeList = append(nodeList, node)
		}
		node = node.parent
	}
	for _, iter := range nodeList {
		iter.parent = u.parent
	}
	return node
}

const (
	bbTop = iota
	bbNonHeader
	bbReducible
	bbSelf
	bbIrreducible
	bbDead
	bbLast
)

const (
	unvisited       = math.MaxInt32
	maxNonBackPreds = 32 * 1024
)

type HavlakLoopFinder struct {
	cfg          *ControlFlowGraph
	lsg          *LoopStructureGraph
	nonBackPreds [][]int
	backPreds    [][]int
	number       *Dictionary
	header       []int
	kind         []int
	last         []int
	nodes        []*UnionFindNode
}

func (f *HavlakLoopFinder) isAncestor(w, v int) bool {
	return w <= v && v <= f.last[w]
}

func (f *HavlakLoopFinder) doDFS(currentNode *BasicBlock, current int) int {
	f.nodes[current].initNode(currentNode, current)
	f.number.atPut(currentNode, current)
	lastID := current
	for _, target := range currentNode.outEdges {
		if n, _ := f.number.at(target); n == unvisited {
			lastID = f.doDFS(target, lastID+1)
		}
	}
	f.last[current] = lastID
	return lastID
}

func (f *HavlakLoopFinder) initAllNodes() {
	for _, bb := range f.cfg.basicBlockMap {
		f.number.atPut(bb, unvisited)
	}
	f.doDFS(f.cfg.startNode, 0)
}

func (f *HavlakLoopFinder) identifyEdges(size int) {
	for w := 0; w < size; w++ {
		f.header[w] = 0
		f.kind[w] = bbNonHeader
		nodeW := f.nodes[w].bb
		if nodeW == nil {
			f.kind[w] = bbDead
		} else {
			f.processEdges(nodeW, w)
		}
	}
}

func (f *HavlakLoopFinder) processEdges(nodeW *BasicBlock, w int) {
	for _, nodeV := range nodeW.inEdges {
		v, _ := f.number.at(nodeV)
		if v != unvisited {
			if f.isAncestor(w, v) {
				f.backPreds[w] = append(f.backPreds[w], v)
			} else {
				f.nonBackPreds[w] = setAdd(f.nonBackPreds[w], v)
			}
		}
	}
}

func (f *HavlakLoopFinder) findLoops() {
	if f.cfg.startNode == nil {
		return
	}
	size := len(f.cfg.basicBlockMap)
	f.nonBackPreds = make([][]int, size)
	f.backPreds = make([][]int, size)
	f.number = newDictionary()
	f.header = make([]int, size)
	f.kind = make([]int, size)
	f.last = make([]int, size)
	f.nodes = make([]*UnionFindNode, size)
	for i := range f.nodes {
		f.nodes[i] = &UnionFindNode{}
	}

	f.initAllNodes()
	f.identifyEdges(size)

	// The start node is the root of every other loop.
	f.header[0] = 0
	for w := size - 1; w >= 0; w-- {
		var nodePool []*UnionFindNode // 'P' in Havlak's paper
		nodeW := f.nodes[w].bb
		if nodeW != nil {
			f.stepD(w, &nodePool)
			workList := append([]*UnionFindNode(nil), nodePool...)
			if len(nodePool) != 0 {
				f.kind[w] = bbReducible
			}
			for len(workList) > 0 {
				x := workList[0]
				workList = workList[1:]
				if len(f.nonBackPreds[x.dfsNumber]) > maxNonBackPreds {
					return
				}
				f.stepEProcessNonBackPreds(w, &nodePool, &workList, x)
			}
			if len(nodePool) > 0 || f.kind[w] == bbSelf {
				loop := f.lsg.createNewLoop(nodeW, f.kind[w] != bbIrreducible)
				f.setLoopAttributes(w, nodePool, loop)
			}
		}
	}
}

func (f *HavlakLoopFinder) stepD(w int, nodePool *[]*UnionFindNode) {
	for _, v := range f.backPreds[w] {
		if v != w {
			*nodePool = append(*nodePool, f.nodes[v].findSet())
		} else {
			f.kind[w] = bbSelf
		}
	}
}

func (f *HavlakLoopFinder) stepEProcessNonBackPreds(w int, nodePool, workList *[]*UnionFindNode, x *UnionFindNode) {
	for _, iter := range f.nonBackPreds[x.dfsNumber] {
		y := f.nodes[iter]
		ydash := y.findSet()
		if !f.isAncestor(w, ydash.dfsNumber) {
			f.kind[w] = bbIrreducible
			f.nonBackPreds[w] = setAdd(f.nonBackPreds[w], ydash.dfsNumber)
		} else if ydash.dfsNumber != w && !contains(*nodePool, ydash) {
			*workList = append(*workList, ydash)
			*nodePool = append(*nodePool, ydash)
		}
	}
}

func (f *HavlakLoopFinder) setLoopAttributes(w int, nodePool []*UnionFindNode, loop *SimpleLoop) {
	f.nodes[w].loop = loop
	for _, node := range nodePool {
		f.header[node.dfsNumber] = w
		node.parent = f.nodes[w]
		if node.loop != nil {
			node.loop.setParent(loop)
		} else {
			loop.basicBlocks = setAdd(loop.basicBlocks, node.bb)
		}
	}
}

type LoopTesterApp struct {
	cfg *ControlFlowGraph
	lsg *LoopStructureGraph
}

func (a *LoopTesterApp) buildDiamond(start int) int {
	bb0 := start
	a.cfg.addEdge(bb0, bb0+1)
	a.cfg.addEdge(bb0, bb0+2)
	a.cfg.addEdge(bb0+1, bb0+3)
	a.cfg.addEdge(bb0+2, bb0+3)
	return bb0 + 3
}

func (a *LoopTesterApp) buildConnect(start, end int) {
	a.cfg.addEdge(start, end)
}

func (a *LoopTesterApp) buildStraight(start, n int) int {
	for i := 0; i < n; i++ {
		a.buildConnect(start+i, start+i+1)
	}
	return start + n
}

func (a *LoopTesterApp) buildBaseLoop(from int) int {
	header := a.buildStraight(from, 1)
	diamond1 := a.buildDiamond(header)
	d11 := a.buildStraight(diamond1, 1)
	diamond2 := a.buildDiamond(d11)
	footer := a.buildStraight(diamond2, 1)
	a.buildConnect(diamond2, d11)
	a.buildConnect(diamond1, header)
	a.buildConnect(footer, from)
	return a.buildStraight(footer, 1)
}

func (a *LoopTesterApp) constructSimpleCFG() {
	a.cfg.createNode(0)
	a.buildBaseLoop(0)
	a.cfg.createNode(1)
	a.cfg.addEdge(0, 2)
}

func (a *LoopTesterApp) constructCFG(parLoops, pparLoops, ppparLoops int) {
	n := 2
	for parlooptrees := 0; parlooptrees < parLoops; parlooptrees++ {
		a.cfg.createNode(n + 1)
		a.buildConnect(2, n+1)
		n++
		for i := 0; i < pparLoops; i++ {
			top := n
			n = a.buildStraight(n, 1)
			for j := 0; j < ppparLoops; j++ {
				n = a.buildBaseLoop(n)
			}
			bottom := a.buildStraight(n, 1)
			a.buildConnect(n, top)
			n = bottom
		}
		a.buildConnect(n, 1)
	}
}

func (a *LoopTesterApp) findLoops(lsg *LoopStructureGraph) {
	finder := &HavlakLoopFinder{cfg: a.cfg, lsg: lsg}
	finder.findLoops()
}

func main() {
	findLoopIterations := 0
	if len(os.Args) > 1 {
		findLoopIterations, _ = strconv.Atoi(os.Args[1])
	}
	if findLoopIterations <= 0 {
		fmt.Fprintln(os.Stderr, "usage: havlak FIND-LOOP-ITERATIONS")
		os.Exit(2)
	}
	dummyLoops := 1500

	app := &LoopTesterApp{&ControlFlowGraph{}, newLoopStructureGraph(0)}
	app.cfg.createNode(0)
	app.constructSimpleCFG()
	for i := 0; i < dummyLoops; i++ {
		app.findLoops(app.lsg)
	}
	app.constructCFG(10, 10, 5)
	app.findLoops(app.lsg)
	found := 0
	for i := 0; i < findLoopIterations; i++ {
		l := newLoopStructureGraph(found)
		app.findLoops(l)
		found = l.loopCounter
	}
	app.lsg.calculateNestingLevel()

	loops := len(app.lsg.loops)
	nodes := len(app.cfg.basicBlockMap)
	if loops == 6102 && nodes == 5213 {
		fmt.Println("verified")
	} else {
		fmt.Println("wrong")
	}
	fmt.Printf("loops: %d\n", loops)
	fmt.Printf("blocks: %d\n", nodes)
	fmt.Printf("deepest nesting: %d\n", app.lsg.root.nestingLevel)
	fmt.Printf("loops found again: %d\n", found)
}
