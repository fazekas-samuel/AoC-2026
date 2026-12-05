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

    const sequence = "roygbv";
    const len = 6;
    var position: u8 = 'r';
    var dist_t: u16 = 0;
    var dests_to_remove = std.ArrayList(u8).empty;
    defer dests_to_remove.deinit(init.gpa);
    var destinations = std.AutoHashMap(u8, u16).init(init.gpa);
    defer destinations.deinit();

    inline for (sequence) |waypoint| {
        try destinations.put(waypoint, 0);
    }

    for (input) |destination| {
        if (destinations.getPtr(destination)) |Ptr| {
            Ptr.* += 1;
        }
    }
    var iterator = destinations.iterator();
    while (iterator.next()) |entries| {
        if (entries.value_ptr.* == 0) {
            try dests_to_remove.append(init.gpa, entries.key_ptr.*);
        } else { // -1 for the transiton
            dist_t += len * (entries.value_ptr.* - 1);
        }
    }
    for (dests_to_remove.items) |destination| {
        _ = destinations.remove(destination);
    }
    // now calculate the transitons

    while (destinations.count() > 0) {
        var distance: u8 = len;
        while (distance > 0) : (distance -= 1) {
            const destination = sequence[dest(try index(position), distance, len)];
            if (destinations.contains(destination)) {
                dist_t += distance;
                position = destination;
                _ = destinations.remove(destination);
                break;
            }
        }
    }
    try output.print("the robot travelled {d} units with the optimised route.\n", .{dist_t});
    try output.flush();
}

const destinationError = error{noSuchDestination};
fn index(character: u8) !u8 {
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

fn dist(p: u8, d: u8, len: u8) u8 {
    return if (p < d) d - p else len - p + d;
}

fn dest(p: u8, r: u8, len: u8) u8 {
    return (p + r) % len;
}
