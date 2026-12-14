const std = @import("std");
const ws = @import("websocket");

test "buffer: Writer does not leak old heap buffer when growing non-pooled buffer across size classes" {
    const allocator = std.testing.allocator;
    const io = std.testing.io;

    var bp = try ws.buffer.Provider.init(io, allocator, .{ .count = 0, .size = 0, .max = 1024 * 1024 });
    defer bp.deinit();

    var dumb: [32]u8 = undefined;
    // Start small (16 bytes, slab bucket), then grow past 4096 bytes so allocator.resize()
    // must return false and ensureTotalCapacity() allocates a new buffer.
    const initial = try allocator.alloc(u8, 16);
    var w = ws.buffer.Writer.init(initial, false, &bp, &dumb);
    defer w.deinit();

    const chunk: [512]u8 = @splat('A');
    for (0..16) |_| {
        try w.writeAll(&chunk);
    }
    try std.testing.expectEqual(@as(usize, 512 * 16), w.pos);
}
