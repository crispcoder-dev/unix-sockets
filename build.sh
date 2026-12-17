create_build() {
    if [ ! -e build ]; then
        mkdir build
    fi
}

compile() {
    g++ -std=c++11 server.cpp -o server || exit 1
    mv server build/server
    g++ -std=c++11 client.cpp -o client || exit 1
    mv client build/client
}

create_build
compile
