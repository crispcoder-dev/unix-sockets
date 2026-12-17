#include "stdio.h"
#include "stdlib.h"
#include "sys/socket.h"
#include "sys/un.h"
#include "unistd.h"
#include <cstring>

int main(int argc, char **argv) {

  // create socket file descriptor
  int server_sockfd = socket(AF_UNIX, SOCK_STREAM, 0);
  if (server_sockfd == -1) {
    perror("socket");
    exit(EXIT_FAILURE);
  }

  // Define socket address
  struct sockaddr_un server_sockaddr;
  memset(&server_sockaddr, 0, sizeof(struct sockaddr_un));
  server_sockaddr.sun_family = AF_UNIX;
  strncpy(server_sockaddr.sun_path, "/tmp/my_socket",
          sizeof(server_sockaddr.sun_path) - 1);
  unlink(server_sockaddr.sun_path);

  // bind address to socket file descriptor
  if (bind(server_sockfd, (struct sockaddr *)&server_sockaddr,
           sizeof(struct sockaddr_un)) == -1) {
    perror("bind");
    close(server_sockfd);
    unlink(server_sockaddr.sun_path);
    exit(EXIT_FAILURE);
  }

  // listen for connections
  if (listen(server_sockfd, 5) == -1) {
    perror("listen");
    close(server_sockfd);
    unlink(server_sockaddr.sun_path);
    exit(EXIT_FAILURE);
  }

  // Continuously accept new connections and echo responses
  char buffer[256];
  while (true) {
    int client_sockfd = accept(server_sockfd, NULL, NULL);
    if (client_sockfd == -1) {
      perror("accept");
      continue;
    }

    ssize_t n = read(client_sockfd, buffer, sizeof(buffer));
    // read() error
    if (n < 0) {
      perror("read");
      close(client_sockfd);
      continue;
    }
    // No bytes to read
    else if (n == 0) {
      close(client_sockfd);
      continue;
    }
    // Bytes were received
    else if (n > 0) {
      printf("Bytes Read: %ld\n", n);
      printf("Received: %.*s\n", (int)n, buffer);

      const char *message = "Hello, Client! I received: ";
      // Write prefix message to client
      if (write(client_sockfd, message, strlen(message)) == -1) {
        perror("write");
        close(client_sockfd);
        continue;
      }

      // Write received bytes back to client
      if (write(client_sockfd, buffer, n) == -1) {
        perror("write");
        close(client_sockfd);
        continue;
      }
      // Close client connection after successful echo
      close(client_sockfd);
    }
  }

  // Close the server socket and release the file descriptor
  close(server_sockfd);
  unlink(server_sockaddr.sun_path);
  return 0;
}
