# Multi-stage build for optimal image size

# Stage 1: Build
FROM maven:3.9-eclipse-temurin-21 AS builder

WORKDIR /app

# Copy pom.xml and download dependencies (better layer caching)
COPY pom.xml .
RUN mvn dependency:go-offline -B

# Copy source and build
COPY src ./src
RUN mvn clean package -DskipTests

# Stage 2: Development (with hot reload capabilities)
FROM maven:3.9-eclipse-temurin-21 AS development

WORKDIR /app

# Copy only pom.xml and source for development
# config.yml should be mounted as a volume, not copied
COPY pom.xml .
COPY src ./src

# Expose ports including debug port
EXPOSE 8080 8081 5005

# Build the JAR and run it (debug config is in docker-compose.yml)
CMD ["sh", "-c", "mvn clean package -DskipTests && java -jar target/dropwizard-demo-1.0-SNAPSHOT.jar server config.yml"]

# Stage 3: Production Runtime
FROM eclipse-temurin:21-jre-alpine AS production

WORKDIR /app

# Copy JAR and config from builder
COPY --from=builder /app/target/dropwizard-demo-1.0-SNAPSHOT.jar /app/app.jar
COPY config.yml /app/config.yml

# Expose ports
EXPOSE 8080 8081

# Health check
HEALTHCHECK --interval=30s --timeout=3s --start-period=30s --retries=3 \
  CMD wget --no-verbose --tries=1 --spider http://localhost:8081/healthcheck || exit 1

# Run application with JVM options
ENTRYPOINT ["java", "-Xmx512m", "-Xms256m", "-jar", "/app/app.jar", "server", "/app/config.yml"]