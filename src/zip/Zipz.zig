const std = @import("std");

const Entry = @import("Entry.zig").Entry;

pub const Zip = struct {
    data: []const u8,
    entries: []Entry,

    pub fn deinit(self: *Zip, allocator: std.mem.Allocator) void {
        allocator.free(self.entries);
    }
};
