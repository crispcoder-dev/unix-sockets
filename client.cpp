#include "sys/socket.h"
#include "sys/un.h"
#include "stdio.h"
#include "stdlib.h"
#include "unistd.h"


int main(int argc, char**argv){

    int sockfd = socket(AF_UNIX, SOCK_STREAM, 0);
    if(sockfd == -1) {
        perror("socket");
        exit(EXIT_FAILURE);
    }

    struct sockaddr_un client_addr;
    memset(&client_addr, 0, sizeof(struct sockaddr_un));
    client_addr.sun_family = AF_UNIX;
    strncpy(client_addr.sun_path, "/tmp/my_socket", sizeof(client_addr.sun_path) -1);

    if (connect(sockfd, (struct sockaddr *)&client_addr, sizeof(struct sockaddr_un)) == -1) {
        perror("connect");
        exit(EXIT_FAILURE);
    }


    char *message = "Hello, Server!\0";
    if(write(sockfd, message, strlen(message)) == -1){
        perror("write");
        exit(EXIT_FAILURE);
    }

    close(sockfd);

    return 0;
}
