#include <string.h>
#include <getopt.h>
#include <fcntl.h>
#include <sys/socket.h>
#include <sys/time.h>
#include <unistd.h>

#include "byedpi/error.h"
#include "byedpi/params.h"
#include "ciadpi_bridge.h"

extern int server_fd;

struct params default_params = {
        .await_int = 10,
        .ipv6 = 1,
        .resolve = 1,
        .udp = 1,
        .max_open = 512,
        .bfsize = 16384,
        .baddr = {
            .in6 = { .sin6_family = AF_INET6 }
        },
        .laddr = {
            .in = { .sin_family = AF_INET }
        },
        .debug = 0
};

void reset_params(void) {
    clear_params(NULL, NULL);
    params = default_params;
    server_fd = -1;
}

int start_proxy(int argc, char **argv) {
    if (server_fd > 0) {
        LOG(LOG_S, "proxy already running");
        return -1;
    }
    LOG(LOG_S, "starting proxy with %d args", argc);

    // In-process restart: drop leftover dp/mempool counters from the previous run.
    reset_params();
    optind = 1;

    int result = ciadpi_main(argc, argv);

    LOG(LOG_S, "proxy return code %d", result);

    return result;
}

int proxy_running(void) {
    if (server_fd > 0) {
        return 1;
    }
    return 0;
}

int stop_proxy(void) {
    LOG(LOG_S, "send shutdown to proxy");
    if (server_fd <= 0) {
        LOG(LOG_S, "proxy is not running");
        return -1;
    }
    
    struct sockaddr_in addr;
    socklen_t addr_len = sizeof(addr);
    getsockname(server_fd, (struct sockaddr *)&addr, &addr_len);
    int port = ntohs(addr.sin_port);
    
    int sock = socket(AF_INET, SOCK_STREAM, 0);
    if (sock < 0) {
        LOG(LOG_S, "Unable to create socket for stock closing");
        return -1;
    }

    struct timeval timeout;
    timeout.tv_sec = 0;
    timeout.tv_usec = 500000;
    setsockopt(sock, SOL_SOCKET, SO_SNDTIMEO, &timeout, sizeof(timeout));
    struct sockaddr_in serv_addr;
    memset(&serv_addr, 0, sizeof(serv_addr));
    serv_addr.sin_family = AF_INET;
    serv_addr.sin_port = htons(port);
    inet_pton(AF_INET, "127.0.0.1", &serv_addr.sin_addr);
    
    if (connect(sock, (struct sockaddr *)&serv_addr, sizeof(serv_addr)) != 0) {
        LOG(LOG_S, "Unable to connect via socket");
        close(sock);
        return -1;
    }
    
    shutdown(server_fd, SHUT_RDWR);
    int dummy = open("/dev/null", O_RDONLY);
    if (dummy >= 0) {
        dup2(dummy, server_fd);
        close(dummy);
    }
    unsigned char socks5_hello[] = {0xff, 0x0, 0x1};
    send(sock, socks5_hello, sizeof(socks5_hello), 0);
    close(sock);
    usleep(50000);
    if (server_fd > 0) {
        close(server_fd);
        server_fd = -1;
    }
    
    return 0;
}

int stop_proxy_tun(void) {
    if (server_fd <= 0) {
        LOG(LOG_S, "proxy is not running");
        return -1;
    }
    shutdown(server_fd, SHUT_RDWR);
    close(server_fd);
    server_fd = -1;
    return 0;
}
