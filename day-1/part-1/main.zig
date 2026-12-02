const std = @import("std");
const fetch = @import("fetch.zig");

pub fn main(init: std.process.Init) !void {
    const Ctx = struct {
        vals: []const u32,
        pub fn lessThan(ctx: @This(), a: usize, b: usize) bool {
            return ctx.vals[a] < ctx.vals[b];
        }
    };
    const stdout = std.Io.File.stdout();

    var out_buf: [4096]u8 = undefined;
    var file_writer = std.Io.File.writer(stdout, init.io, &out_buf);
    const output = &file_writer.interface;

    const input = try fetch.fetchInput(init, 2026, 1);
    defer init.gpa.free(input);

    var nums = std.AutoArrayHashMapUnmanaged(u32, u32).empty;
    defer nums.deinit(init.gpa);

    var lines = std.mem.tokenizeScalar(u8, input, '\n');

    while (lines.next()) |line| {
        const num = try std.fmt.parseUnsigned(u32, line, 10);
        if (nums.getPtr(num)) |record| {
            record.* += 1;
        } else try nums.put(init.gpa, num, 1);
    }
    nums.sort(Ctx{ .vals = nums.values() });
    const keys = nums.keys();
    const len = keys.len;
    const first = keys[len - 1];
    const second = keys[len - 2];
    const third = keys[len - 3];
    const res: u32 = first * second * third;
    try output.print(
        "The 3 most frequent numbers are {}, {} and {} their product is {}\n",
        .{ first, second, third, res },
    );
    try output.flush();
}
