const std = @import("std");

pub const Env = struct {
    bytes: []u8,
    map: std.StringHashMap([]const u8),

    pub fn deinit(self: *Env, gpa: std.mem.Allocator) void {
        self.map.deinit();
        gpa.free(self.bytes);
    }
};

fn fetchEnv(init: std.process.Init) !Env {
    const envbytes = try std.Io.Dir.cwd().readFileAlloc(init.io, ".env", init.gpa, .limited(64 * 1024));
    errdefer init.gpa.free(envbytes);
    var enviter = std.mem.tokenizeScalar(u8, envbytes, '\n');
    var env = std.StringHashMap([]const u8).init(init.gpa);
    errdefer env.deinit();

    while (enviter.next()) |raw| {
        const line = std.mem.trim(u8, raw, " \t\r");
        if (line.len == 0 or line[0] == '#') continue;
        const eq = std.mem.findScalar(u8, line, '=') orelse continue;
        const key = std.mem.trim(u8, line[0..eq], " \t");
        var val = std.mem.trim(u8, line[eq + 1 ..], " \t");
        if (val.len >= 2 and (val[0] == '"' or val[0] == '\'') and val[val.len - 1] == val[0])
            val = val[1 .. val.len - 1];
        try env.put(key, val);
    }
    return .{ .bytes = envbytes, .map = env };
}

pub fn fetchInput(init: std.process.Init, year: u16, day: u8) ![]u8 {
    const path = try std.mem.Allocator.print(init.gpa, "day-{d}/input.txt", .{day});
    defer init.gpa.free(path);

    if (std.Io.Dir.cwd().readFileAlloc(init.io, path, init.gpa, .limited(64 * 1024))) |value| {
        return value; // caller frees
    } else |err| switch (err) {
        error.FileNotFound => {
            var env = try fetchEnv(init);
            defer env.deinit(init.gpa);

            const session_token = env.map.get("SESSIONTOKEN") orelse return error.MissingToken;

            const cookie = try std.mem.Allocator.print(init.gpa, "session={s}", .{session_token});
            defer init.gpa.free(cookie);
            const url = try std.mem.Allocator.print(init.gpa, "https://adventofcode.com/{d}/day/{d}/input", .{ year, day });
            defer init.gpa.free(url);

            const r = try std.process.run(init.gpa, init.io, .{ .argv = &.{ "curl", "-fsS", "-b", cookie, url } });
            defer init.gpa.free(r.stderr);
            errdefer init.gpa.free(r.stdout);

            if (!r.term.success()) return error.CurlFailed;

            try std.Io.Dir.cwd().writeFile(init.io, .{ .sub_path = path, .data = r.stdout });
            return r.stdout; // caller frees
        },
        else => |e| return e,
    }
}
