# Multi-stage Dockerfile to create a large image for testing DLC timeout issues
FROM ubuntu:22.04 as base

# Install basic tools
RUN apt-get update && apt-get install -y \
    curl \
    wget \
    python3 \
    python3-pip \
    build-essential \
    && rm -rf /var/lib/apt/lists/*

# Stage 1: Create large files to simulate a heavy application
FROM base as heavy-stage-1
WORKDIR /app/data1
# Create ~2GB of data
RUN dd if=/dev/zero of=large_file_1.bin bs=1M count=2048
RUN dd if=/dev/urandom of=random_data_1.bin bs=1M count=1024
# Add some variation to create different layers
RUN echo "Stage 1 complete" > stage1.txt

# Stage 2: Add more large files
FROM heavy-stage-1 as heavy-stage-2
WORKDIR /app/data2
# Create another ~2GB of data
RUN dd if=/dev/zero of=large_file_2.bin bs=1M count=2048
RUN dd if=/dev/urandom of=random_data_2.bin bs=1M count=1024
RUN echo "Stage 2 complete" > stage2.txt

# Stage 3: Add dependencies and more data
FROM heavy-stage-2 as heavy-stage-3
WORKDIR /app/data3
# Install some heavy packages to add more layers
RUN apt-get update && apt-get install -y \
    gcc \
    g++ \
    make \
    cmake \
    git \
    nodejs \
    npm \
    && rm -rf /var/lib/apt/lists/*

# Create more large files
RUN dd if=/dev/zero of=large_file_3.bin bs=1M count=2048
RUN dd if=/dev/urandom of=random_data_3.bin bs=1M count=1024
RUN echo "Stage 3 complete" > stage3.txt

# Stage 4: Final stage with application code
FROM heavy-stage-3 as final
WORKDIR /app

# Copy application files (simulate real app structure)
COPY app.py requirements.txt ./
RUN pip3 install -r requirements.txt

# Create final large files to reach ~10GB total
WORKDIR /app/data4
RUN dd if=/dev/zero of=large_file_4.bin bs=1M count=2048
RUN dd if=/dev/urandom of=random_data_4.bin bs=1M count=1024

# Add some final application setup
WORKDIR /app
RUN echo "#!/bin/bash\necho 'Large image test application started'\npython3 app.py" > start.sh
RUN chmod +x start.sh

EXPOSE 8080
CMD ["./start.sh"]
