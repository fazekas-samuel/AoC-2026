const std = @import("std");
const fetch = @import("fetch.zig");

pub fn main(init: std.process.Init) !void {
    const stdout = std.Io.File.stdout();

    var out_buf: [4096]u8 = undefined;
    var file_writer = std.Io.File.writer(stdout, init.io, &out_buf);
    const output = &file_writer.interface;

    const rawinput = try fetch.fetchInput(init, 2026, 2);
    defer init.gpa.free(rawinput);
    const input = std.mem.trim(u8, rawinput, " \r\n");

    const len = 6;
    var position: u8 = 'r';
    var dist_t: u16 = 0;

    for (input) |destination| {
        const dest_index = try getindex(destination);
        const pos_index = try getindex(position);
        const dist: u8 = getDist(pos_index, dest_index, len);

        dist_t += dist;
        position = destination;
    }

    try output.print("the robot travelled {d} units.\n", .{dist_t});
    try output.flush();
}

//sequence: roygbv
const destinationError = error{noSuchDestination};
fn getindex(character: u8) !u8 {
    return switch (character) {
        'r' => 0,
        'o' => 1,
        'y' => 2,
        'g' => 3,
        'b' => 4,
        'v' => 5,
        else => {
            std.debug.print("{}\n", .{character});
            return destinationError.noSuchDestination;
        },
    };
}

fn getDist(p: u8, d: u8, len: usize) u8 {
    return if (p < d) d - p else len - p + d;
}
