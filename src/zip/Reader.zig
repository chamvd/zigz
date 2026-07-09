const std = @import("std");

pub const Reader = struct {
    bytes: []const u8,
    pos: usize,

    pub fn init(bytes: []const u8, pos: usize) Reader {
        return .{ .bytes = bytes, .pos = pos };
    }

    pub fn readBytes(self: *Reader, len: usize) ![]const u8 {
        if (len > self.bytes.len - self.pos) return error.TooShort;

        const value = self.bytes[self.pos..][0..len];
        self.pos += len;
        return value;
    }

    pub fn readU8(self: *Reader) !u8 {
        return (try self.readBytes(1))[0];
    }

    pub fn readU16(self: *Reader) !u16 {
        return std.mem.readInt(u16, (try self.readBytes(2))[0..2], .little);
    }

    pub fn readU32(self: *Reader) !u32 {
        return std.mem.readInt(u32, (try self.readBytes(4))[0..4], .little);
    }

    pub fn readU64(self: *Reader) !u64 {
        return std.mem.readInt(u64, (try self.readBytes(8))[0..8], .little);
    }

    pub fn seek(self: *Reader, pos: usize) !void {
        if (pos > self.bytes.len) return error.TooShort;
        self.pos = pos;
    }

    pub fn skip(self: *Reader, len: usize) !void {
        _ = try self.readBytes(len);
    }
};
