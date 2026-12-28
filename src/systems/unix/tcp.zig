const std = @import("std");
const linux = std.os.linux;
const posix = std.posix;

pub const TCPErrors = error{
    ADDRINUSE,
    BADF,
    ENOTSOCK,
    EOPNOTSUPP,
    UNEXPECTED,
};

pub fn describe_tcp_errors(err: TCPErrors) []const u8 {
    return switch (err) {
        .ADDRINUSE => "Address in use",
        .BADF => "Bad file descriptor",
        .ENOTSOCK => "Not a socket",
        .EOPNOTSUPP => "Operation not supported",
        .UNEXPECTED => "Unexpected error",
    };
}


pub fn socket(domain: i32, typ: i32, protocol: i32) TCPErrors!i32 {
    const fd = posix.system.socket(domain, typ, protocol);
    if (fd < 0) {
        switch (posix.system.errno(fd)) {
            .ADDRINUSE => return TCPErrors.ADDRINUSE,
            .BADF => return TCPErrors.BADF,
            .ENOTSOCK => return TCPErrors.ENOTSOCK,
            .EOPNOTSUPP => return TCPErrors.EOPNOTSUPP,
            else => return TCPErrors.UNEXPECTED,
        }
    }
    return fd;
}

pub fn listen(fd: i32, backlog: u31) TCPErrors!void {
    switch (posix.system.errno(posix.system.listen(fd, backlog))) {
        .ADDRINUSE => return TCPErrors.ADDRINUSE,
        .BADF => return TCPErrors.BADF,
        .ENOTSOCK => return TCPErrors.UNEXPECTED,
        .EOPNOTSUPP => return TCPErrors.UNEXPECTED,
        else => return TCPErrors.UNEXPECTED,
    }
}
