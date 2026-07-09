const std = @import("std");

pub const Entry = @This();

name: []const u8,
compression: u16,
flags: u16,
crc32: u32,
compressed_size: u32,
uncompressed_size: u32,
local_header_offset: u32,

pub fn isDir(self: Entry) bool {
    return self.name.len > 0 and self.name[self.name.len - 1] == '/';
}

pub fn basename(self: Entry) []const u8 {
    const path = trimTrailingSlash(self.name);
    if (std.mem.lastIndexOfScalar(u8, path, '/')) |i| {
        return path[i + 1 ..];
    }
    return path;
}

pub fn dirname(self: Entry) []const u8 {
    const path = trimTrailingSlash(self.name);
    if (std.mem.lastIndexOfScalar(u8, path, '/')) |i| {
        return path[0..i];
    }
    return "";
}

fn trimTrailingSlash(path: []const u8) []const u8 {
    if (path.len > 0 and path[path.len - 1] == '/') {
        return path[0 .. path.len - 1];
    }
    return path;
}
