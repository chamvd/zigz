const std = @import("std");

const Zip = @import("Zipz.zig").Zip;
const Entry = @import("Entry.zig").Entry;
const Reader = @import("Reader.zig").Reader;
const models = @import("models.zig");

pub fn extract(
    io: std.Io,
    allocator: std.mem.Allocator,
    zip: Zip,
    output_path: []const u8,
) !void {
    var cwd = std.Io.Dir.cwd();
    const target_path = if (output_path.len == 0) "." else output_path;

    if (!std.mem.eql(u8, target_path, ".")) {
        try cwd.createDirPath(io, target_path);
    }

    var out_dir = try cwd.openDir(io, target_path, .{});
    defer out_dir.close(io);

    for (zip.entries) |entry| {
        try validateEntryPath(entry.name);

        if (entry.isDir()) {
            const dir_path = entry.name[0 .. entry.name.len - 1];
            if (dir_path.len > 0) try out_dir.createDirPath(io, dir_path);
            continue;
        }

        const parent = entry.dirname();
        if (parent.len > 0) try out_dir.createDirPath(io, parent);

        const compressed = try compressedData(zip, entry);
        switch (entry.compression) {
            0 => try writeEntry(io, out_dir, entry, compressed),
            8 => {
                const output = try inflate(allocator, compressed);
                defer allocator.free(output);
                try writeEntry(io, out_dir, entry, output);
            },
            else => return error.UnsupportedCompression,
        }
    }
}

fn compressedData(zip: Zip, entry: Entry) ![]const u8 {
    var reader = Reader{
        .bytes = zip.data,
        .pos = entry.local_header_offset,
    };

    const magic = try reader.readU32();
    if (magic != models.local_file_header_magic) {
        return error.BadLocalFileHeader;
    }

    try reader.skip(22);
    const name_len = try reader.readU16();
    const extra_len = try reader.readU16();

    const start = reader.pos + name_len + extra_len;
    const compressed_size: usize = @intCast(entry.compressed_size);
    const end = start + compressed_size;
    if (end > zip.data.len) return error.TooShort;

    return zip.data[start..end];
}

fn inflate(allocator: std.mem.Allocator, compressed: []const u8) ![]u8 {
    var input: std.Io.Reader = .fixed(compressed);
    var output: std.Io.Writer.Allocating = .init(allocator);
    errdefer output.deinit();

    var decompressor: std.compress.flate.Decompress = .init(&input, .raw, &.{});
    _ = try decompressor.reader.streamRemaining(&output.writer);

    return output.toOwnedSlice();
}

fn writeEntry(io: std.Io, dir: std.Io.Dir, entry: Entry, data: []const u8) !void {
    const expected_len: usize = @intCast(entry.uncompressed_size);
    if (data.len != expected_len) return error.BadUncompressedSize;
    if (std.hash.crc.Crc32.hash(data) != entry.crc32) return error.BadCrc32;

    try dir.writeFile(io, .{
        .sub_path = entry.name,
        .data = data,
    });
}

fn validateEntryPath(path: []const u8) !void {
    if (path.len == 0) return error.BadPath;
    if (path[0] == '/') return error.BadPath;
    if (std.mem.indexOfScalar(u8, path, '\\') != null) return error.BadPath;

    var parts = std.mem.splitScalar(u8, path, '/');
    while (parts.next()) |part| {
        if (part.len == 0) continue;
        if (std.mem.eql(u8, part, ".") or std.mem.eql(u8, part, "..")) {
            return error.BadPath;
        }
    }
}
