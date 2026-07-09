pub const Entry = @import("zip/Entry.zig").Entry;
pub const Parser = @import("zip/Parser.zig").Parser;
pub const Zip = @import("zip/Zipz.zig").Zip;
pub const extract = @import("zip/extract.zig").extract;

test "imports" {
    _ = Entry;
    _ = Parser;
    _ = Zip;
    _ = extract;
}
