#include <stdio.h>

#define SQUARE(x) ((x) * (x))

typedef struct {
    int id;
    double value;
} item_t;

static int add(int a, int b) { return a + b; }

int main(void) {
    item_t item = {.id = 1, .value = 2.5};
    printf("%d %f\n", add(item.id, SQUARE(3)), item.value);
    return 0;
}
