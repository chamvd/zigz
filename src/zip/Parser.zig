const std = @import("std");
const Allocator = std.mem.Allocator;

const models = @import("models.zig");
const Entry = @import("Entry.zig").Entry;
const Reader = @import("Reader.zig").Reader;
const Zip = @import("Zipz.zig").Zip;

pub const Parser = @This();

allocator: Allocator,
data: []const u8,

pub fn parse(self: Parser) !Zip {
    const eocd = try self.findEocd();
    const entries = try self.readCentralDirectory(eocd);

    return .{
        .data = self.data,
        .entries = entries,
    };
}

fn findEocd(self: Parser) !models.EOCD {
    if (self.data.len < 22) return error.NotFound;

    const end = self.data.len - 22;
    const start = end - @min(end, 65535);
    var pos = end;

    while (true) : (pos -= 1) {
        if (std.mem.readInt(u32, self.data[pos..][0..4], .little) == models.end_of_central_directory_magic) {
            const comment_length = std.mem.readInt(u16, self.data[pos + 20 ..][0..2], .little);
            if (pos + 22 + comment_length == self.data.len) {
                var reader = Reader.init(self.data, pos);
                const eocd = try models.EOCD.init(&reader);
                if (eocd.magic != models.end_of_central_directory_magic) return error.BadEndOfCentralDirectory;
                return eocd;
            }
        }

        if (pos == start) break;
    }

    return error.NotFound;
}

fn readCentralDirectory(self: Parser, eocd: models.EOCD) ![]Entry {
    const total: usize = eocd.total_entries;
    const entries = try self.allocator.alloc(Entry, total);
    errdefer self.allocator.free(entries);

    var reader = Reader.init(self.data, eocd.central_directory_offset);
    for (entries) |*entry| {
        const cdfh = try models.CDFH.init(&reader);
        if (cdfh.magic != models.central_directory_file_header_magic) {
            return error.BadCentralDirectoryHeader;
        }

        entry.* = .{
            .name = cdfh.filename,
            .compression = cdfh.compression,
            .flags = cdfh.flags,
            .crc32 = cdfh.crc32,
            .compressed_size = cdfh.compressed_size,
            .uncompressed_size = cdfh.uncompressed_size,
            .local_header_offset = cdfh.local_header_offset,
        };
    }

    return entries;
}
