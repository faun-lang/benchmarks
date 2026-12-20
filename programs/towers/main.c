// Towers: solve the towers of Hanoi again and again, each pile a linked stack of disks.
#include <stdio.h>
#include <stdlib.h>

typedef struct Disk {
    long size;
    struct Disk *below;
} Disk;

static Disk *piles[3];
static long moves;

static void put(int pile, Disk *disk) {
    if (piles[pile] && disk->size > piles[pile]->size) {
        fputs("a larger disk on a smaller one\n", stderr);
        exit(1);
    }
    disk->below = piles[pile];
    piles[pile] = disk;
}

static Disk *take(int pile) {
    Disk *disk = piles[pile];
    piles[pile] = disk->below;
    return disk;
}

static void move(int disks, int from, int to) {
    if (disks == 0) return;
    int via = 3 - from - to;
    move(disks - 1, from, via);
    put(to, take(from));
    moves++;
    move(disks - 1, via, to);
}

int main(int argc, char **argv) {
    long runs = argc > 1 ? atol(argv[1]) : 1;
    long sizes = 0;
    for (long run = 0; run < runs; run++) {
        for (long size = run + 12; size >= run; size--) {
            Disk *disk = malloc(sizeof *disk);
            disk->size = size;
            put(0, disk);
        }
        move(13, 0, 1);
        while (piles[1]) {
            Disk *disk = take(1);
            sizes += disk->size;
            free(disk);
        }
    }
    printf("%ld %ld\n", moves, sizes);
}
