const std = @import("std");
const ws = @import("websocket");

const SliceSource = struct {
    data: []const u8,
    pos: usize = 0,
    pub fn read(self: *SliceSource, buf: []u8) !usize {
        const rem = self.data[self.pos..];
        const n = @min(rem.len, buf.len);
        @memcpy(buf[0..n], rem[0..n]);
        self.pos += n;
        return n;
    }
};

test "proto: compressed control frame (RSV1=1 on ping) must be rejected per RFC 7692" {
    const allocator = std.testing.allocator;
    const io = std.testing.io;

    var bp = try ws.buffer.Provider.init(io, allocator, .{ .count = 1, .size = 64, .max = 1024 });
    defer bp.deinit();

    var static_buf: [64]u8 = undefined;
    var reader = ws.proto.Reader.init(&static_buf, &bp, .{});
    defer reader.deinit();

    const deflated = [_]u8{ 0x01, 0x02, 0x00, 0xfd, 0xff, 'h', 'i' };
    var frame_buf: [32]u8 = undefined;
    const hdr = ws.proto.writeFrameHeader(&frame_buf, .ping, deflated.len, true);
    @memcpy(frame_buf[hdr.len .. hdr.len + deflated.len], &deflated);

    var src = SliceSource{ .data = frame_buf[0 .. hdr.len + deflated.len] };
    try reader.fill(&src);
    try std.testing.expectError(error.ReservedFlags, reader.read());
}
