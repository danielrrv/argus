const std = @import("std");
const os = std.os;

const Intent = @import("interfaces.zig").Intent;
const Source = @import("interfaces.zig").Source;
const Monitor = @import("interfaces.zig").Monitor;

const TcpListener = @import("../listeners/tcp.zig").TcpListener;

//Selector represents the underlying I/O notification mechanism (epoll, kqueue, iocp, etc.)
const Selector: Monitor = switch (os.builtin.os.tag) {
    .linux => @import("epoll.zig"),
    // .windows => return .iocp,
    .macos => @import("kqueue.zig"),
    else => {},
};

const Poll = struct {
    selector: Monitor,
    fn init() Poll {
        return Poll{
            .selector = Selector.init(),
        };
    }
    fn register(self: *Poll, source: *Source, intent: Intent) !void {
        self.selector.register(source, intent);
    }

    fn poll(_: *Poll, epoll_fd: i32, events: [*]anyopaque, maxevents: u32, timeout: i32) void {
        Selector.current().monitor(Selector.init(), epoll_fd, events, maxevents, timeout);
    }
};

test "Selector current returns correct value" {
    var listener = try TcpListener.bind(null, std.io.getStdOut().io, "127.0.0.1", 8080);
    defer listener.deinit();

    const poll = Poll.init();
    poll.register(&listener, Intent.Read);
}
