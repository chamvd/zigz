const std = @import("std");

const Parser = @import("zip/Parser.zig").Parser;
const extract = @import("zip/extract.zig").extract;

pub fn main(init: std.process.Init) !void {
    const allocator = init.gpa;

    var args = try init.minimal.args.iterateAllocator(allocator);
    defer args.deinit();

    _ = args.skip();
    var had_args = false;
    while (args.next()) |path| {
        had_args = true;
        try extractZip(init.io, allocator, path);
    }

    if (!had_args) std.debug.print("usage: zig build run -- <archive.zip> [...]\n", .{});
}

fn extractZip(io: std.Io, allocator: std.mem.Allocator, path: []const u8) !void {
    const data = try std.Io.Dir.cwd().readFileAlloc(io, path, allocator, .limited(1024 * 1024 * 1024));
    defer allocator.free(data);

    var parser = Parser{
        .allocator = allocator,
        .data = data,
    };
    var zip = try parser.parse();
    defer zip.deinit(allocator);

    const output_path = std.fs.path.dirname(path) orelse ".";
    try extract(io, allocator, zip, output_path);

    std.debug.print("extracted {s} -> {s}\n", .{ path, output_path });
}
