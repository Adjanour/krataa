const std = @import("std");

pub fn main(init: std.process.Init) !void {
    try std.Io.File.stdout().writeStreamingAll(init.io, "Hello World");

    // a better way to do it
    var buffer: [496]u8 = undefined;

    var stdout_impl = std.Io.File.stdout().writer(init.io, &buffer);

    var stdout = &stdout_impl.interface;

    // with the interface now we can call print

    try stdout.print("Hello {d}", .{56});
}
