# Build stage
## Use Debian-based Node image to avoid musl/glibc/prisma engine compatibility issues
FROM public.ecr.aws/docker/library/node:20-slim AS builder

WORKDIR /app

# Install OpenSSL for Prisma (required for Prisma to detect OpenSSL version)
RUN apt-get update && apt-get install -y openssl libssl-dev ca-certificates && rm -rf /var/lib/apt/lists/*

# Copy package files and prisma schema
COPY package*.json ./
COPY prisma ./prisma/

# Install deps (including dev deps if needed) and generate Prisma client in builder
RUN npm ci
# Generate Prisma Client once in the builder stage. If Prisma needs to download
# native engines, this will happen here for a glibc-based image which is more
# stable than alpine/musl for Prisma binaries.
# Ignore checksum errors (common in CI/CD environments)
# Retry logic with exponential backoff to handle transient network errors from Prisma CDN
RUN for i in 1 2 3 4 5; do \
  echo "Attempting Prisma generate (attempt $i/5)..." && \
  PRISMA_ENGINES_CHECKSUM_IGNORE_MISSING=1 npx prisma generate && \
  echo "Prisma generate succeeded on attempt $i" && \
  break || \
  (echo "Prisma generate attempt $i failed, retrying in $((i * 2)) seconds..." && \
   sleep $((i * 2)) && \
   [ $i -eq 5 ] && echo "Prisma generate failed after 5 attempts" && exit 1); \
done

## Production stage
FROM public.ecr.aws/docker/library/node:20-slim

WORKDIR /app

# Install system deps required by Prisma runtime (openssl)
RUN apt-get update && apt-get install -y openssl libssl-dev ca-certificates && rm -rf /var/lib/apt/lists/*

# Install only production dependencies
COPY package*.json ./
RUN npm ci --only=production

# Copy generated Prisma client and node_modules from builder to avoid running
# `prisma generate` again in the production image (avoids re-downloading engines)
COPY --from=builder /app/node_modules ./node_modules
COPY --from=builder /app/node_modules/.prisma ./node_modules/.prisma

# Copy Prisma schema and application code
COPY prisma ./prisma/
COPY src ./src/

# Create non-root user
RUN addgroup --gid 1001 nodejs || true && \
    adduser --uid 1001 --gid 1001 --disabled-password --gecos "" nodejs || true

USER nodejs

# Expose port
EXPOSE 5002

# Health check
HEALTHCHECK --interval=30s --timeout=3s --start-period=10s --retries=3 \
  CMD node -e "require('http').get('http://localhost:5002/health', (r) => {process.exit(r.statusCode === 200 ? 0 : 1)})"

# Start server
CMD ["node", "src/server.js"]

