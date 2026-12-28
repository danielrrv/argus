const std = @import("std");
const posix = std.posix;
const builtin = @import("builtin");

const Source = @import("../poll/interfaces.zig").Source;
const listen = @import("../systems/unix/tcp.zig").listen;
const socket = @import("../systems/unix/tcp.zig").socket;
const TCPErrors = @import("../systems//unix//tcp.zig");

const TcpListener = struct {
    handle: std.Io.net.Socket.Handle,

    pub fn as_onwed_fd(self: *TcpListener) std.Io.net.Socket.Handle {
        return self.handle;
    }

    fn init() Source {
        return Source{
            .as_owned_fd = &as_onwed_fd,
            ._bindFn = &bind,
            ._deinitFn = &deinit,
            ._initFn = &init,
        };
    }

    pub fn deinit(self: *TcpListener) void {
        if (self.handle != 0) {
            // Close the file descriptor if needed
            // _ = std.os.close(self.handle);
            self.handle = 0;
        }
    }

    pub fn bind(_: *TcpListener, io: std.Io, address: []const u8, port: u16) !TcpListener {
        const ipAddress = try std.Io.net.IpAddress.parse(address, port);
        const sockt = try ipAddress.bind(io, .{ .mode = std.Io.net.Socket.Mode.stream, .protocol = std.Io.net.Protocol.tcp });
        return TcpListener.init(sockt.handle);
    }
};
