const std = @import("std");
const builtin = @import("builtin");
const os = std.os;
const linux = std.os.linux;
const posix = std.posix;
//Intent represents the type of I/O operation we are interested in (read or write)
const Intent = enum {
    Write,
    Read,
};

pub const EventRuntime = switch (builtin.os.tag) {
    .linux => linux.epoll_event,
    .macos => posix.Kevent,
    else => @compileError("Unsupported platform"),
};

//Interface to event sources for I/O notifications
pub const Source = struct {
    owned_fd: std.Io.net.Socket.Handle,
    _initFn: *const fn (fd: i32) Source,
    _deinitFn: *const fn (self: *Source) void,
    _bindFn: *const fn (self: *Source, io: std.Io, address: []const u8, port: u16) Source,

    pub fn init(owned_fd: i32) Source {
        return Source{
            .owned_fd = owned_fd,
        };
    }
    pub fn deinit(self: *Source) void {
        return self._deinitFn(self);
    }
    pub fn as_owned_fd(self: *Source) std.Io.net.Socket.Handle {
        return self.owned_fd;
    }
    pub fn bind(self: *Source, io: std.Io, address: []const u8, port: u16) !Source {
        return self._bindFn(self, io, address, port);
    }
};

pub const Monitor = struct {
    // _ptr: *anyopaque,

    _ep: i32,
    _initFn: *const fn (fd: i32) Monitor,
    _deinitFn: *const fn (self: *anyopaque) void,
    _register: *const fn (fd: u32, intent: Intent) anyerror!void,
    _unregister: *const fn (fd: u32) anyerror!void,
    _monitorFn: *const fn (self: *anyopaque, epoll_fd: i32, events: []EventRuntime.current(), maxevents: u32, timeout: i32) anyerror!void,

    pub fn init(self: *Monitor, ep: i32) Monitor {
        return self._initFn(ep);
    }

    pub fn deinit(self: *Monitor) void {
        return self._deinitFn(self);
    }

    pub fn monitor(self: *Monitor, epoll_fd: i32, events: []EventRuntime.current(), maxevents: u32, timeout: i32) anyerror!void {
        return self._monitorFn(epoll_fd, events, maxevents, timeout);
    }

    pub fn register(self: *Monitor, fd: u32, intent: Intent) anyerror!void {
        return self._register(fd, intent);
    }

    pub fn unregister(self: *Monitor, fd: u32) anyerror!void {
        return self._unregister(fd);
    }
};
