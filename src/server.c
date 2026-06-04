#ifdef _WIN32
#define _WIN32_WINNT 0x0601
#include <winsock2.h>
#include <ws2tcpip.h>
#pragma comment(lib, "ws2_32.lib")
typedef SOCKET socket_t;
#define close_socket closesocket
#else
#include <arpa/inet.h>
#include <netinet/in.h>
#include <sys/socket.h>
#include <unistd.h>
typedef int socket_t;
#define INVALID_SOCKET (-1)
#define SOCKET_ERROR (-1)
#define close_socket close
#endif

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

#define DEFAULT_PORT 8090
#define BUFFER_SIZE 4096
#define PUBLIC_DIR "public"

static const char *content_type_for(const char *path)
{
    const char *ext = strrchr(path, '.');
    if (ext == NULL) {
        return "application/octet-stream";
    }
    if (strcmp(ext, ".html") == 0) return "text/html; charset=utf-8";
    if (strcmp(ext, ".css") == 0) return "text/css; charset=utf-8";
    if (strcmp(ext, ".js") == 0) return "application/javascript; charset=utf-8";
    if (strcmp(ext, ".png") == 0) return "image/png";
    if (strcmp(ext, ".jpg") == 0 || strcmp(ext, ".jpeg") == 0) return "image/jpeg";
    if (strcmp(ext, ".gif") == 0) return "image/gif";
    if (strcmp(ext, ".txt") == 0) return "text/plain; charset=utf-8";
    return "application/octet-stream";
}

static int send_all(socket_t client, const char *data, size_t length)
{
    size_t sent = 0;
    while (sent < length) {
        int n = send(client, data + sent, (int)(length - sent), 0);
        if (n <= 0) {
            return -1;
        }
        sent += (size_t)n;
    }
    return 0;
}

static void send_text_response(socket_t client, int status, const char *status_text, const char *body)
{
    char header[512];
    int body_len = (int)strlen(body);
    int header_len = snprintf(
        header,
        sizeof(header),
        "HTTP/1.1 %d %s\r\n"
        "Content-Type: text/html; charset=utf-8\r\n"
        "Content-Length: %d\r\n"
        "Connection: close\r\n"
        "\r\n",
        status,
        status_text,
        body_len
    );

    send_all(client, header, (size_t)header_len);
    send_all(client, body, (size_t)body_len);
}

static int build_file_path(const char *url_path, char *file_path, size_t file_path_size)
{
    char clean_path[1024];
    char path_only[1024];
    char *query;
    size_t i;

    if (strstr(url_path, "..") != NULL) {
        return -1;
    }

    snprintf(path_only, sizeof(path_only), "%s", url_path);
    query = strchr(path_only, '?');
    if (query != NULL) {
        *query = '\0';
    }

    if (strcmp(path_only, "/") == 0) {
        snprintf(clean_path, sizeof(clean_path), "/index.html");
    } else {
        snprintf(clean_path, sizeof(clean_path), "%s", path_only);
    }

    for (i = 0; clean_path[i] != '\0'; i++) {
        if (clean_path[i] == '\\') {
            return -1;
        }
    }

    snprintf(file_path, file_path_size, "%s%s", PUBLIC_DIR, clean_path);
    return 0;
}

static int send_file_response(socket_t client, const char *file_path)
{
    FILE *file = fopen(file_path, "rb");
    char header[512];
    char buffer[BUFFER_SIZE];
    long file_size;
    size_t n;
    int header_len;

    if (file == NULL) {
        send_text_response(
            client,
            404,
            "Not Found",
            "<!doctype html><html><body><h1>404 Not Found</h1><p>File not found.</p></body></html>"
        );
        return 404;
    }

    fseek(file, 0, SEEK_END);
    file_size = ftell(file);
    fseek(file, 0, SEEK_SET);

    header_len = snprintf(
        header,
        sizeof(header),
        "HTTP/1.1 200 OK\r\n"
        "Content-Type: %s\r\n"
        "Content-Length: %ld\r\n"
        "Connection: close\r\n"
        "\r\n",
        content_type_for(file_path),
        file_size
    );

    send_all(client, header, (size_t)header_len);
    while ((n = fread(buffer, 1, sizeof(buffer), file)) > 0) {
        if (send_all(client, buffer, n) != 0) {
            break;
        }
    }

    fclose(file);
    return 200;
}

static void log_request(const char *method, const char *path, int status)
{
    time_t now = time(NULL);
    struct tm *local = localtime(&now);
    char timestamp[32];

    if (local != NULL) {
        strftime(timestamp, sizeof(timestamp), "%Y-%m-%d %H:%M:%S", local);
    } else {
        snprintf(timestamp, sizeof(timestamp), "unknown-time");
    }

    printf("[%s] %s %s -> %d\n", timestamp, method, path, status);
    fflush(stdout);
}

static void handle_client(socket_t client)
{
    char request[BUFFER_SIZE];
    char method[16];
    char path[1024];
    char version[32];
    char file_path[1200];
    int status;
    int received;

    received = recv(client, request, sizeof(request) - 1, 0);
    if (received <= 0) {
        close_socket(client);
        return;
    }
    request[received] = '\0';

    if (sscanf(request, "%15s %1023s %31s", method, path, version) != 3) {
        send_text_response(
            client,
            400,
            "Bad Request",
            "<!doctype html><html><body><h1>400 Bad Request</h1></body></html>"
        );
        log_request("-", "-", 400);
        close_socket(client);
        return;
    }

    if (strcmp(method, "GET") != 0) {
        send_text_response(
            client,
            405,
            "Method Not Allowed",
            "<!doctype html><html><body><h1>405 Method Not Allowed</h1><p>Only GET is supported.</p></body></html>"
        );
        log_request(method, path, 405);
        close_socket(client);
        return;
    }

    if (build_file_path(path, file_path, sizeof(file_path)) != 0) {
        send_text_response(
            client,
            403,
            "Forbidden",
            "<!doctype html><html><body><h1>403 Forbidden</h1></body></html>"
        );
        log_request(method, path, 403);
        close_socket(client);
        return;
    }

    status = send_file_response(client, file_path);
    log_request(method, path, status);
    close_socket(client);
}

static int initialize_network(void)
{
#ifdef _WIN32
    WSADATA wsa_data;
    return WSAStartup(MAKEWORD(2, 2), &wsa_data);
#else
    return 0;
#endif
}

static void cleanup_network(void)
{
#ifdef _WIN32
    WSACleanup();
#endif
}

int main(int argc, char *argv[])
{
    int port = DEFAULT_PORT;
    socket_t server;
    struct sockaddr_in address;
    int opt = 1;

    if (argc >= 2) {
        port = atoi(argv[1]);
        if (port <= 0 || port > 65535) {
            fprintf(stderr, "Invalid port: %s\n", argv[1]);
            return 1;
        }
    }

    if (initialize_network() != 0) {
        fprintf(stderr, "Failed to initialize network.\n");
        return 1;
    }

    server = socket(AF_INET, SOCK_STREAM, 0);
    if (server == INVALID_SOCKET) {
        fprintf(stderr, "Failed to create socket.\n");
        cleanup_network();
        return 1;
    }

    setsockopt(server, SOL_SOCKET, SO_REUSEADDR, (const char *)&opt, sizeof(opt));

    memset(&address, 0, sizeof(address));
    address.sin_family = AF_INET;
    address.sin_addr.s_addr = htonl(INADDR_ANY);
    address.sin_port = htons((unsigned short)port);

    if (bind(server, (struct sockaddr *)&address, sizeof(address)) == SOCKET_ERROR) {
        fprintf(stderr, "Failed to bind port %d.\n", port);
        close_socket(server);
        cleanup_network();
        return 1;
    }

    if (listen(server, 10) == SOCKET_ERROR) {
        fprintf(stderr, "Failed to listen.\n");
        close_socket(server);
        cleanup_network();
        return 1;
    }

    printf("C HTTP server started: http://localhost:%d\n", port);
    printf("Serving files from ./%s\n", PUBLIC_DIR);
    printf("Press Ctrl+C to stop.\n");

    for (;;) {
        socket_t client = accept(server, NULL, NULL);
        if (client == INVALID_SOCKET) {
            continue;
        }
        handle_client(client);
    }

    close_socket(server);
    cleanup_network();
    return 0;
}
