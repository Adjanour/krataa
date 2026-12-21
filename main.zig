const std = @import("std");

const Io = std.Io;

const CountingWriter = struct {
    offset: u64,
    underlying_writer: *Io.Writer,

    pub fn init(writer: *Io.Writer) CountingWriter {
        return .{ .offset = 0, .underlying_writer = writer };
    }

    pub fn writeAll(self: *CountingWriter, bytes: []const u8) !void {
        try self.underlying_writer.writeAll(bytes);
        self.offset += bytes.len;
    }

    pub fn print(
        self: *CountingWriter,
        comptime fmt: []const u8,
        args: anytype,
    ) !void {
        // TODO (Bernard): Make CountingWriter implement Io.Writer gradually
        // for now well determine the formatted length before writing
        const len = std.fmt.count(fmt, args);

        try self.underlying_writer.print(fmt, args);
        self.offset += len;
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

    var object_offsets: std.ArrayList(u64) = .empty;
    defer object_offsets.deinit(init.gpa);

    // write the header once
    try counter.writeAll("%PDF-1.7\n");

    // write objects
    var starting_offset = counter.offset;

    try counter.writeAll("1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n");
    try object_offsets.append(init.gpa, starting_offset);

    starting_offset = counter.offset;
    try counter.writeAll("2 0 obj\n<<\n/Type /Pages\n/Kids [3 0 R]\n/Count 1\n>>\nendobj\n");
    try object_offsets.append(init.gpa, starting_offset);

    starting_offset = counter.offset;

    try counter.writeAll("3 0 obj\n" ++
        "<<\n" ++
        "/Type /Page\n" ++
        "/Parent 2 0 R\n" ++
        "/MediaBox [0 0 612 792]\n" ++
        "/Resources << >>\n" ++
        "/Contents 4 0 R\n" ++
        ">>\n" ++
        "endobj\n");

    try object_offsets.append(init.gpa, starting_offset);

    const content =
        "100 100 200 150 re\n" ++
        "S\n";

    starting_offset = counter.offset;

    try counter.writeAll("4 0 obj\n");
    try counter.print("<< /Length {d} >>\n", .{content.len});
    try counter.writeAll("stream\n");
    try counter.writeAll(content);
    try counter.writeAll("\nendstream\nendobj\n");

    try object_offsets.append(init.gpa, starting_offset);

    const xref_offset = counter.offset;

    const size = object_offsets.items.len + 1; // includes object 0

    try counter.writeAll("xref\n");
    try counter.print("0 {d}\n", .{size});
    try counter.writeAll("0000000000 65535 f \n");

    for (object_offsets.items) |offset| {
        try counter.print("{d:0>10} 00000 n \n", .{offset});
    }

    try counter.print(
        "trailer\n<< /Size {d} /Root 1 0 R >>\nstartxref\n{d}\n%%EOF\n",
        .{ size, xref_offset },
    );

    try writer.interface.flush();
    std.debug.print("Offsets {any}", .{object_offsets.items});
    std.debug.print("{d}", .{object_offsets.items.len});
}
