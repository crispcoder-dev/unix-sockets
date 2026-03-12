create_target() {
    if [ ! -e target ]; then
        mkdir target
    fi
}

compile() {
    g++ -std=c++11 server.cpp -o server
    mv server target/server
    g++ -std=c++11 client.cpp -o client
    mv client target/client
}

create_target
compile
