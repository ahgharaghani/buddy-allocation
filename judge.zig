// judge.zig -- invariant-validating judge for the buddy allocator (buddy.h).
//
//   - Reads commands from stdin: alloc <size>, free <id>, checkleak, finalreport
//   - Poisons freed blocks (0xAA) to expose use-after-free in student code
//   - Verifies structural invariants (bounds, alignment, granted size, overlap)
//   - Verifies full coalescing on checkleak
//
// The judge only depends on libc (no Zig runtime), so the object it compiles
// to can be linked by gcc or clang. Build it with:
//   zig build-obj judge.zig -I. -lc -O ReleaseSafe -fPIC -fno-stack-check -fstrip -fsingle-threaded -femit-bin=judge.o
// Then:
//   gcc -c solution.c -o solution.o
//   gcc solution.o judge.o -o judge

pub const c = @cImport({
    @cInclude("stdio.h");
    @cInclude("stdlib.h");
    @cInclude("buddy.h");
});

// Replace Zig's default panic handler (stack traces, std.Io) with one that
// only uses libc. Otherwise the object needs Zig runtime and OS-internal
// symbols (ntdll on Windows) that gcc/clang do not link by default.
pub const panic = @import("std").debug.FullPanic(judge_panic);

fn judge_panic(msg: []const u8, _: ?usize) noreturn {
    _ = c.fflush(null);
    _ = c.printf("HARD FAIL: judge panic: %.*s\n", @as(c_int, @intCast(msg.len)), msg.ptr);
    _ = c.fflush(null);
    c.exit(3);
}

// ==================== Arena backing ====================

pub var arena_memory: [c.ARENA_SIZE]u8 align(64) = undefined;
var arena_acquire_count: u32 = 0;
var arena_released: bool = false;

pub export fn acquire_arena(len: c_ulong) callconv(.c) ?[*]u8 {
    arena_acquire_count += 1;
    if (arena_acquire_count > 1) {
        hard_fail("acquire_arena called more than once", .{});
    }
    if (len != c.ARENA_SIZE) {
        hard_fail("acquire_arena(%llu) != ARENA_SIZE", .{@as(c_ulonglong, len)});
    }
    // Poison initial memory with 0xCC (uninitialised)
    @memset(&arena_memory, 0xCC);
    arena_released = false;
    return &arena_memory;
}

pub export fn release_arena(ptr: ?[*]u8, len: c_ulong) callconv(.c) void {
    if (ptr != &arena_memory or len != c.ARENA_SIZE) {
        hard_fail("release_arena called with invalid pointer or size", .{});
    }
    arena_released = true;
}

pub fn reset_arena() void {
    arena_acquire_count = 0;
    arena_released = false;
    @memset(&arena_memory, 0);
}

// ==================== Judge bookkeeping ====================

// One record per `alloc` command, successful or not, so that block ids
// follow the order of `alloc` calls (a DENIED alloc still consumes an id).
pub const BlockRecord = struct {
    alive: bool = false,
    base: [*]u8 = undefined,
    size: c.u64 = 0,
};

const MAX_ALLOC_COMMANDS = 1 << 20;
var blocks: [MAX_ALLOC_COMMANDS]BlockRecord = undefined;
var block_count: usize = 0;
var live_blocks: usize = 0;

fn hard_fail(comptime fmt: [*:0]const u8, args: anytype) noreturn {
    _ = c.fflush(null);
    _ = @call(.auto, c.printf, .{"HARD FAIL: "});
    _ = @call(.auto, c.printf, .{fmt} ++ args);
    _ = c.puts("");
    _ = c.fflush(null);
    c.exit(2);
}

// ==================== Judge commands ====================

pub fn cmd_alloc(size: c.u64) void {
    const block_id = block_count;

    if (block_id >= MAX_ALLOC_COMMANDS) {
        hard_fail("test data error: more than %d alloc commands", .{@as(c_int, MAX_ALLOC_COMMANDS)});
    }
    if (live_blocks >= c.MAX_BLOCKS) {
        hard_fail("test data error: alloc %d would exceed MAX_BLOCKS live blocks", .{@as(c_int, @intCast(block_id))});
    }

    var granted: c.u64 = 0;
    const base_ptr = c.block_alloc(size, &granted);

    block_count += 1;
    blocks[block_id] = .{};

    if (base_ptr == null) {
        _ = c.puts("DENIED");
        return;
    }

    const id: c_int = @intCast(block_id);
    const g: c_ulonglong = granted;
    const base_addr = @intFromPtr(base_ptr);
    const arena_addr = @intFromPtr(&arena_memory);

    // Invariant 1: granted is a power of two, >= MIN_BLOCK_SIZE, >= size
    if (granted < c.MIN_BLOCK_SIZE or (granted & (granted - 1)) != 0) {
        hard_fail("block %d granted size (%llu) is not a power of 2 >= MIN_BLOCK_SIZE", .{ id, g });
    }
    if (granted < size) {
        hard_fail("block %d granted size (%llu) is smaller than requested (%llu)", .{ id, g, @as(c_ulonglong, size) });
    }

    // Invariant 2: inside the arena
    if (base_addr < arena_addr or base_addr + granted > arena_addr + c.ARENA_SIZE) {
        hard_fail("block %d falls outside the arena", .{id});
    }

    // Invariant 3: aligned to its own size
    const offset: c_ulonglong = base_addr - arena_addr;
    if (offset % granted != 0) {
        hard_fail("block %d offset (%llu) is not aligned to granted size (%llu)", .{ id, offset, g });
    }

    // Invariant 4: no overlap with any other allocated block
    for (blocks[0..block_id], 0..) |other, idx| {
        if (!other.alive) continue;
        const other_addr = @intFromPtr(other.base);
        if (base_addr < other_addr + other.size and other_addr < base_addr + granted) {
            hard_fail("block %d overlaps allocated block %d", .{ id, @as(c_int, @intCast(idx)) });
        }
    }

    blocks[block_id] = .{ .alive = true, .base = @ptrCast(base_ptr), .size = granted };
    live_blocks += 1;

    _ = c.printf("%llu\n", offset);
}

pub fn cmd_free(id: c_ulonglong) void {
    if (id >= block_count or !blocks[@intCast(id)].alive) {
        hard_fail("free references block %llu which is not allocated", .{id});
    }

    const b = &blocks[@intCast(id)];
    c.block_free(@ptrCast(b.base));

    // Poison the freed block: a student reading it afterwards sees 0xAA.
    @memset(b.base[0..@intCast(b.size)], 0xAA);
    b.alive = false;
    live_blocks -= 1;

    _ = c.puts("OK");
}

pub fn cmd_checkleak() void {
    // With every block freed, the allocator must be able to hand out the
    // whole arena as a single block again: proof of full coalescing.
    for (blocks[0..block_count], 0..) |b, i| {
        if (b.alive) {
            hard_fail("checkleak called while block %d is still allocated", .{@as(c_int, @intCast(i))});
        }
    }
    var granted: c.u64 = 0;
    const root = c.block_alloc(c.ARENA_SIZE, &granted);
    if (root == null or granted != c.ARENA_SIZE or @intFromPtr(root) != @intFromPtr(&arena_memory)) {
        hard_fail("checkleak: arena did not coalesce back to a single ARENA_SIZE block", .{});
    }
    c.block_free(root);
    _ = c.puts("ARENA_OK");
}

pub fn cmd_finalreport() void {
    _ = c.printf("BLOCKS %d", @as(c_int, @intCast(live_blocks)));
    for (blocks[0..block_count], 0..) |b, i| {
        if (b.alive) {
            const offset: c_ulonglong = @intFromPtr(b.base) - @intFromPtr(&arena_memory);
            _ = c.printf(" %d %llu %llu", @as(c_int, @intCast(i)), offset, @as(c_ulonglong, b.size));
        }
    }
    _ = c.printf("\n");
}

// ==================== Entry point ====================

fn eql(a: []const u8, comptime b: []const u8) bool {
    if (a.len != b.len) return false;
    for (a, b) |x, y| {
        if (x != y) return false;
    }
    return true;
}

fn read_arg(comptime name: [*:0]const u8) c_ulonglong {
    var arg: c_ulonglong = 0;
    if (c.scanf("%llu", &arg) != 1) hard_fail("malformed %s argument", .{name});
    return arg;
}

export fn main() callconv(.c) c_int {
    c.buddy_init();

    var buf: [32]u8 = undefined;
    while (c.scanf("%31s", &buf) == 1) {
        var len: usize = 0;
        while (buf[len] != 0) len += 1;
        const cmd = buf[0..len];

        if (eql(cmd, "alloc")) {
            cmd_alloc(read_arg("alloc"));
        } else if (eql(cmd, "free")) {
            cmd_free(read_arg("free"));
        } else if (eql(cmd, "checkleak")) {
            cmd_checkleak();
        } else if (eql(cmd, "finalreport")) {
            cmd_finalreport();
        } else {
            hard_fail("unknown command '%s'", .{@as([*:0]const u8, @ptrCast(&buf))});
        }
    }

    // Free whatever is still allocated, then shut down.
    for (blocks[0..block_count]) |b| {
        if (b.alive) c.block_free(@ptrCast(b.base));
    }
    c.buddy_shutdown();
    return 0;
}
