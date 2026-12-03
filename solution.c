/* solution.c -- starting point for your buddy allocator.
 * Implement the four functions below. Do not use malloc, calloc, realloc
 * or free: all memory must come from acquire_arena. */
#include "buddy.h"

void buddy_init(void) {
    /* TODO: call acquire_arena(ARENA_SIZE) exactly once and set up your
     * data structures. */
}

void buddy_shutdown(void) {
    /* TODO: give the arena back with release_arena. */
}

char *block_alloc(u64 size, u64 *granted) {
    /* TODO */
    (void)size;
    (void)granted;
    return 0;
}

void block_free(char *block) {
    /* TODO */
    (void)block;
}
