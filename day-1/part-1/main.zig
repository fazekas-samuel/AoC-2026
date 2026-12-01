const std = @import("std");
pub fn main(init: std.process.Init) !void {
    const Ctx = struct {
        vals: []const u64,
        pub fn lessThan(ctx: @This(), a: usize, b: usize) bool {
            return ctx.vals[a] < ctx.vals[b];
        }
    };
    const stdin = std.Io.File.stdin();
    const stdout = std.Io.File.stdout();

    var out_buf: [4096]u8 = undefined;
    var file_writer = std.Io.File.writer(stdout, init.io, &out_buf);
    const output = &file_writer.interface;

    var in_buf: [4096]u8 = undefined;
    var file_reader = std.Io.File.reader(stdin, init.io, &in_buf);
    const input = &file_reader.interface;

    var nums = std.AutoArrayHashMapUnmanaged(u64, u64).empty;

    defer nums.deinit(init.gpa);
    while (try input.takeDelimiter('\n')) |line| {
        const num = std.fmt.parseUnsigned(u64, line, 10) catch break;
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
    const res: u64 = first * second * third;
    try output.print(
        "The 3 most frequent numbers are {}, {} and {} their product is {}\n",
        .{ first, second, third, res },
    );
    try output.flush();
}
