const std = @import("std");

const Io = std.Io;

const CountingWriter = struct {
    offset: u64,
    writer: *Io.Writer,

    pub fn init(extern_writer: *Io.Writer) CountingWriter {
        return .{ .offset = 0, .writer = extern_writer };
    }

    pub fn writeAll(self: *CountingWriter, bytes: []const u8) !void {
        try self.writer.writeAll(bytes);
        self.offset += bytes.len;
    }
};

pub fn main(init: std.process.Init) !void {
    const io = init.io;

    const file_path = "book.pdf";

    var file = try std.Io.Dir.cwd().createFile(io, file_path, .{});
    defer file.close(io);

    var buffer: [16]u8 = undefined;
    var writer = file.writer(io, &buffer);

    var counter = CountingWriter.init(&writer.interface);

    // write the header once
    try counter.writeAll("%PDF-1.7\n");

    // write objects
    const starting_offset = counter.offset;

    try counter.writeAll("1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n");

    try writer.interface.flush();
    std.debug.print("Starting Offset: {d}", .{starting_offset});
}
