/* buddy.h -- shared between the judge and student code.
 * Only these typedefs and declarations. malloc/calloc/realloc/free are
 * not allowed in student code. */
#ifndef BUDDY_H
#define BUDDY_H

typedef unsigned int       u32;
typedef unsigned long long u64;  /* 64 bits on Linux, macOS and Windows */

/* ---------- Constants (fixed by the statement) ---------- */
#define ARENA_SIZE      (1UL << 20)  /* whole memory region, a power of two */
#define MIN_BLOCK_SIZE  (1UL << 6)   /* smallest block that can be granted  */
#define MAX_BLOCKS      64           /* blocks allocated at the same time   */

/* ---------- Provided by the judge (student code calls these) ---------- */

/* The only source of real memory. Call acquire_arena EXACTLY ONCE, from
 * buddy_init, with ARENA_SIZE. A second call, or any other length, stops
 * the run immediately. */
extern char *acquire_arena(unsigned long len);
extern void  release_arena(char *ptr, unsigned long len);

/* ---------- Implemented by the student (the judge calls these) ---------- */

/* Acquire the arena via acquire_arena and initialise every data structure
 * needed to manage it (e.g. a table of allocated blocks, free lists). */
void buddy_init(void);

/* Give the arena back via release_arena. Called once, at the very end,
 * after every block has been freed. */
void buddy_shutdown(void);

/* Round `size` up to the smallest power of two that is at least both
 * `size` and MIN_BLOCK_SIZE, store it in *granted, and return the address
 * of the allocated block inside the arena. Return 0 if no free block can
 * serve the request.
 * Placement policy (must match exactly, the judge checks offsets):
 *   1. Among the free blocks that fit, take the smallest one; on a tie,
 *      take the one with the lowest address.
 *   2. When splitting a block, continue with the half that has the lower
 *      address and keep the other half free. */
char *block_alloc(u64 size, u64 *granted);

/* Return the block to the set of free blocks and merge it with its buddy
 * for as long as possible. */
void block_free(char *block);

#endif
