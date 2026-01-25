#include "sys/socket.h"
#include "sys/un.h"
#include "stdio.h"
#include "stdlib.h"
#include "unistd.h"

int main(int argc, char** argv){

    int sockfd = socket(AF_UNIX, SOCK_STREAM, 0);
    if(sockfd == -1){
        perror("socket");
        exit(EXIT_FAILURE);
    }
    printf("sockfd: %d\n", sockfd);

    struct sockaddr_un server_sockaddr;
    memset(&server_sockaddr, 0, sizeof(struct sockaddr_un));
    server_sockaddr.sun_family = AF_UNIX;
    strncpy(server_sockaddr.sun_path, "/tmp/my_socket", sizeof(server_sockaddr.sun_path) -1);
    printf("sockaddr_un.sun_path: %s\n", server_sockaddr.sun_path);

    if(bind(sockfd, (struct sockaddr*)&server_sockaddr, sizeof(struct sockaddr_un)) == -1) {
        perror("bind");
        close(sockfd);
        unlink(server_sockaddr.sun_path);
        exit(EXIT_FAILURE);
    }

    if (listen(sockfd, 5) == -1) {
        perror("listen");
        close(sockfd);
        unlink(server_sockaddr.sun_path);
        exit(EXIT_FAILURE);
    }

    char buffer[256];
    while(true){
        int client_sockfd = accept(sockfd, NULL, NULL);
        if (client_sockfd == -1) {
            perror("accept");
            break;
        }

        ssize_t n = read(client_sockfd, buffer, sizeof(buffer));
        if(n == -1){
            perror("read");
            break;
        }

        if(n > 0){
            printf("Bytes Read: %ld\n", n);
            printf("Received: %.*s\n", n, buffer);

            char *message = "Hello, Client! I received: \0";
            if(write(client_sockfd, message, strlen(message)) == -1){
                perror("write");
                break;
            }

            if(write(client_sockfd, buffer, n) == -1){
                perror("write");
                break;
            }
        }
    }

    close(sockfd);
    unlink(server_sockaddr.sun_path);

    return 0;
}

