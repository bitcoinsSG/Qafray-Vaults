# Use a lightweight Debian-based image
FROM debian:bookworm-slim

# Install required dependencies
RUN apt-get update && apt-get install -y \
    git \
    cmake \
    ninja-build \
    gcc \
    g++ \
    make \
    libssl-dev \
    openssl \
    build-essential \
    libc6-dev \
    pkg-config \
    && rm -rf /var/lib/apt/lists/*

# Build liboqs with shared library support
RUN git clone --branch 0.10.0 https://github.com/open-quantum-safe/liboqs.git && \
    cd liboqs && \
    mkdir build && cd build && \
    cmake -GNinja -DCMAKE_INSTALL_PREFIX=/usr/local -DOQS_ALGS_ENABLED=SPHINCS+ -DBUILD_SHARED_LIBS=ON .. > cmake.log 2>&1 && \
    ninja > ninja.log 2>&1 && ninja install >> ninja.log 2>&1 || { cat cmake.log ninja.log; exit 1; }

# Build oqs-provider
RUN git clone --branch 0.6.0 https://github.com/open-quantum-safe/oqs-provider.git && \
    cd oqs-provider && \
    mkdir build && cd build && \
    cmake -GNinja -DCMAKE_BUILD_TYPE=Release -DCMAKE_PREFIX_PATH=/usr/local -DLIBOQS_LIB_DIR=/usr/local/lib -DLIBOQS_INCLUDE_DIR=/usr/local/include -DLIBOQS_LIB=oqs .. > cmake.log 2>&1 && \
    ninja > ninja.log 2>&1 && ninja install >> ninja.log 2>&1 || { cat cmake.log ninja.log; exit 1; }

# Configure OpenSSL to use the provider
RUN echo 'openssl_conf = openssl_init\n\
\n\
[openssl_init]\n\
providers = provider_sect\n\
\n\
[provider_sect]\n\
default = default_sect\n\
oqsprovider = oqsprovider_sect\n\
\n\
[default_sect]\n\
activate = 1\n\
\n\
[oqsprovider_sect]\n\
module = /usr/lib/x86_64-linux-gnu/ossl-modules/oqsprovider.so\n\
activate = 1' > /etc/ssl/openssl.cnf && chmod 644 /etc/ssl/openssl.cnf

# Copy and configure the entrypoint script
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh
ENTRYPOINT ["/entrypoint.sh"]

