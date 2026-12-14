#include <stdio.h>
#include <stdlib.h>

static void fizzbuzz(int n) {
    if (n % 15 == 0) puts("FizzBuzz");
    else if (n % 3 == 0) puts("Fizz");
    else if (n % 5 == 0) puts("Buzz");
    else printf("%d\n", n);
}

int main(int argc, char **argv) {
    if (argc < 2) {
        fprintf(stderr, "usage: fizzbuzz LAST\n");
        return 2;
    }
    int last = atoi(argv[1]);
    for (int n = 1; n <= last; n++) fizzbuzz(n);
    return 0;
}
