# ==========================================
# Stage 1: Build Environment
# ==========================================
FROM ubuntu:24.04 AS builder

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y \
    build-essential \
    pkg-config \
    git \
    autoconf \
    automake \
    libtool \
    libreadline-dev \
    libcurl4-openssl-dev \
    libssl-dev \
    libzip-dev \
    zlib1g-dev \
    python3-dev \
    udev \
    && rm -rf /var/lib/apt/lists/*

# Compilation directory
WORKDIR /build

# Compile libusb with udev disabled (crucial for containerized dynamic hotplug)
RUN git clone --depth 1 https://github.com/libusb/libusb.git \
    && cd libusb \
    && ./autogen.sh --disable-udev \
    && make -j$(nproc) \
    && make install

# Add custom local library path for libplist/libusbmuxd compilation
ENV PKG_CONFIG_PATH=/usr/local/lib/pkgconfig
ENV LD_LIBRARY_PATH=/usr/local/lib

# Compile the libimobiledevice stack in order of dependency
RUN git clone --depth 1 https://github.com/libimobiledevice/libplist.git \
    && cd libplist && ./autogen.sh && make -j$(nproc) && make install && ldconfig

RUN git clone --depth 1 https://github.com/libimobiledevice/libimobiledevice-glue.git \
    && cd libimobiledevice-glue && ./autogen.sh && make -j$(nproc) && make install && ldconfig

RUN git clone --depth 1 https://github.com/libimobiledevice/libusbmuxd.git \
    && cd libusbmuxd && ./autogen.sh && make -j$(nproc) && make install && ldconfig

RUN git clone --depth 1 https://github.com/libimobiledevice/libtatsu.git \
    && cd libtatsu && ./autogen.sh && make -j$(nproc) && make install && ldconfig

RUN git clone --depth 1 https://github.com/libimobiledevice/libimobiledevice.git \
    && cd libimobiledevice && ./autogen.sh && make -j$(nproc) && make install && ldconfig

RUN git clone --depth 1 https://github.com/libimobiledevice/libirecovery.git \
    && cd libirecovery && ./autogen.sh && make -j$(nproc) && make install && ldconfig

RUN git clone --depth 1 https://github.com/libimobiledevice/idevicerestore.git \
    && cd idevicerestore && ./autogen.sh && make -j$(nproc) && make install && ldconfig

# ==========================================
# Stage 2: Runtime Environment
# ==========================================
FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive

# Install runtime shared libraries and utilities
RUN apt-get update && apt-get install -y \
    libreadline8 \
    libcurl4 \
    libssl3 \
    libzip4 \
    zlib1g \
    usbutils \
    iproute2 \
    curl \
    && rm -rf /var/lib/apt/lists/*

# Copy compiled binaries and shared libraries from builder
COPY --from=builder /usr/local/bin/ /usr/local/bin/
COPY --from=builder /usr/local/lib/ /usr/local/lib/

# Update link caches for the customized shared objects (especially libusb)
RUN ldconfig

ENV LD_LIBRARY_PATH=/usr/local/lib
ENV PKG_CONFIG_PATH=/usr/local/lib/pkgconfig

# Workspace for mounting IPSW files
WORKDIR /recovery

# Default entrypoint
ENTRYPOINT ["/usr/local/bin/idevicerestore"]
