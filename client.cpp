#include "stdio.h"
#include "stdlib.h"
#include "sys/socket.h"
#include "sys/un.h"
#include "unistd.h"
#include <cstring>

int main(int argc, char **argv) {

  int sockfd = socket(AF_UNIX, SOCK_STREAM, 0);
  if (sockfd == -1) {
    perror("socket");
    exit(EXIT_FAILURE);
  }

  struct sockaddr_un client_addr;
  memset(&client_addr, 0, sizeof(struct sockaddr_un));
  client_addr.sun_family = AF_UNIX;
  strncpy(client_addr.sun_path, "/tmp/my_socket",
          sizeof(client_addr.sun_path) - 1);

  if (connect(sockfd, (struct sockaddr *)&client_addr,
              sizeof(struct sockaddr_un)) == -1) {
    perror("connect");
    close(sockfd);
    exit(EXIT_FAILURE);
  }

  const char *message = "Hello, Server!";
  if (write(sockfd, message, strlen(message)) == -1) {
    perror("write");
    close(sockfd);
    exit(EXIT_FAILURE);
  }

  char buffer[256];
  while (true) {
    ssize_t n = read(sockfd, buffer, sizeof(buffer));
    if (n <= 0) {
      perror("read");
      break;
    }

    if (n > 0) {
      printf("Bytes Read: %ld\n", n);
      printf("Received: %.*s\n", (int)n, buffer);
      break;
    }
  }

  close(sockfd);
  return 0;
}
