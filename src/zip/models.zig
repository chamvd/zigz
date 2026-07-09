const Reader = @import("Reader.zig").Reader;

pub const local_file_header_magic: u32 = 0x04034b50;
pub const central_directory_file_header_magic: u32 = 0x02014b50;
pub const end_of_central_directory_magic: u32 = 0x06054b50;

pub const CDFH = struct {
    magic: u32,
    version_made: u16,
    version_needed: u16,
    flags: u16,
    compression: u16,
    modified_time: u16,
    modified_date: u16,
    crc32: u32,
    compressed_size: u32,
    uncompressed_size: u32,
    name_length: u16,
    extra_length: u16,
    comment_length: u16,
    disk_number: u16,
    internal_attr: u16,
    external_attr: u32,
    local_header_offset: u32,

    filename: []const u8,
    extra: []const u8,
    comment: []const u8,

    pub fn init(reader: *Reader) !CDFH {
        var cdfh = CDFH{
            .magic = try reader.readU32(),
            .version_made = try reader.readU16(),
            .version_needed = try reader.readU16(),
            .flags = try reader.readU16(),
            .compression = try reader.readU16(),
            .modified_time = try reader.readU16(),
            .modified_date = try reader.readU16(),
            .crc32 = try reader.readU32(),
            .compressed_size = try reader.readU32(),
            .uncompressed_size = try reader.readU32(),
            .name_length = try reader.readU16(),
            .extra_length = try reader.readU16(),
            .comment_length = try reader.readU16(),
            .disk_number = try reader.readU16(),
            .internal_attr = try reader.readU16(),
            .external_attr = try reader.readU32(),
            .local_header_offset = try reader.readU32(),
            .filename = &.{},
            .extra = &.{},
            .comment = &.{},
        };

        cdfh.filename = try reader.readBytes(cdfh.name_length);
        cdfh.extra = try reader.readBytes(cdfh.extra_length);
        cdfh.comment = try reader.readBytes(cdfh.comment_length);

        return cdfh;
    }
};

pub const EOCD = struct {
    magic: u32,
    disk_number: u16,
    disk_start: u16,
    disk_entries: u16,
    total_entries: u16,
    central_directory_size: u32,
    central_directory_offset: u32,
    comment_length: u16,

    comment: []const u8,

    pub fn init(reader: *Reader) !EOCD {
        var eocd = EOCD{
            .magic = try reader.readU32(),
            .disk_number = try reader.readU16(),
            .disk_start = try reader.readU16(),
            .disk_entries = try reader.readU16(),
            .total_entries = try reader.readU16(),
            .central_directory_size = try reader.readU32(),
            .central_directory_offset = try reader.readU32(),
            .comment_length = try reader.readU16(),
            .comment = &.{},
        };

        eocd.comment = try reader.readBytes(eocd.comment_length);

        return eocd;
    }
};
