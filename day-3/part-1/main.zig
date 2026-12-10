const std = @import("std");
const fetch = @import("fetch.zig");

const Cordinate = struct {
    x: usize,
    y: usize,
};
const Grid = struct {
    const Self = @This();

    buf: []const u8,
    height: usize,
    stride: usize,

    fn isSquare(self: Self, tip_1: Cordinate, tip_2: Cordinate) bool {
        const square_side = tip_2.x - tip_1.x;
        const tip_3 = (tip_1.y + square_side) * self.stride + tip_1.x;
        const tip_4 = (tip_1.y + square_side) * self.stride + tip_2.x;
        if (tip_3 >= self.buf.len) return false else return (self.buf[tip_3] == '#') and (self.buf[tip_4] == '#');
    }
};

pub fn main(init: std.process.Init) !void {
    const io = std.Io;
    const gpa = init.gpa;
    const stdout = io.File.stdout();

    var out_buf: [4096]u8 = undefined;
    var file_writer = io.File.writer(stdout, init.io, &out_buf);
    const output = &file_writer.interface;

    const rawinput = try fetch.fetchInput(init, 2026, 3);
    defer gpa.free(rawinput);

    const input = std.mem.trimEnd(u8, rawinput, " \n\r");
    const stride = std.mem.indexOfScalar(u8, rawinput, '\n').? + 1;
    const height = (input.len + 1) / (stride);
    var square_count: u32 = 0;
    const grid: Grid = .{ .buf = input, .stride = stride, .height = height };

    var rowhashes = std.ArrayList(usize).empty;
    defer rowhashes.deinit(gpa);

    for (0..height - 1) |y| {
        rowhashes.clearRetainingCapacity();
        var pos: usize = 0;
        const start = y * stride;
        while (std.mem.findScalarPos(u8, input[start..][0..stride], pos, '#')) |x| {
            try rowhashes.append(gpa, x);
            pos = x + 1;
        }
        const len = rowhashes.items.len;
        for (rowhashes.items[0..], 0..) |x, i| {
            for (rowhashes.items[i + 1 .. len]) |x_2| {
                const tip_1: Cordinate = .{ .x = x, .y = y };
                const tip_2: Cordinate = .{ .x = x_2, .y = y };
                if (grid.isSquare(tip_1, tip_2)) {
                    square_count += 1;
                    try output.print("sqc {}, tip1{} tip2{} len{} \n", .{ square_count, tip_1, tip_2, len });
                }
            }
        }
    }
    try output.flush();
    try output.print("{}", .{square_count});
    try output.flush();
}
