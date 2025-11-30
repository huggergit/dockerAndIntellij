# Dropwizard + Docker Setup Guide for IntelliJ

This guide walks you through creating a Dropwizard application with Docker support, optimized for development in IntelliJ IDEA.

## Architecture Overview

```mermaid
graph TB
    subgraph "Development Environment"
        IDE[IntelliJ IDEA<br/>Edit Code]
        Browser[Browser/Postman<br/>Test API]
        DBTool[pgAdmin/DBeaver<br/>Database GUI]
    end

    subgraph "Docker Compose"
        subgraph "dropwizard-dev Container"
            Maven[Maven Build]
            App[Dropwizard App<br/>Port 8080/8081]
            Debug[Debug Port 5005]
        end

        subgraph "postgres Container"
            DB[(PostgreSQL 17<br/>Port 5432)]
        end
    end

subgraph "Host Machine"
Code[Source Code<br/>./src]
Config[config.yml]
Cache[Maven Cache<br/>~/.m2]
end

IDE -->|Volume Mount| Code
IDE -->|Volume Mount| Config
Code -->|Mounted| Maven
Config -->|Mounted| App
Cache -->|Mounted| Maven
Maven -->|Builds| App
App -->|SQL Queries| DB
App -.->|Health Check| DB
Browser -->|HTTP| App
DBTool -->|SQL| DB
IDE -.->|Remote Debug| Debug

style App fill:#5B9BD5,stroke:#2E5C8A,color:#fff
style DB fill:#336791,stroke:#1A3A5C,color:#fff
style IDE fill:#8B9DC3,stroke:#4A5F7F,color:#fff
```

## Step 1: Create Dropwizard Project Using Maven Archetype

The proper way to create a Dropwizard project is using the official Maven archetype.

### Using Terminal (Recommended)

Open your terminal in Ubuntu and run:

```bash
mvn archetype:generate \
  -DarchetypeGroupId=io.dropwizard.archetypes \
  -DarchetypeArtifactId=java-simple \
  -DarchetypeVersion=4.0.7 \
  -DgroupId=com.example \
  -DartifactId=dropwizard-demo \
  -Dpackage=com.example.demo \
  -Dname=DropwizardDemo \
  -DinteractiveMode=false
```

**Parameters explained:**
- **archetypeVersion**: `4.0.7` - Latest Dropwizard version
- **groupId**: `com.example` - Your organization/group ID
- **artifactId**: `dropwizard-demo` - Project name (becomes folder name)
- **package**: `com.example.demo` - Java package name
- **name**: `DropwizardDemo` - Main application class name prefix
- **interactiveMode**: `false` - Skip all prompts (non-interactive mode)

### Using IntelliJ IDEA

Alternatively, you can create it directly in IntelliJ:

1. **File → New → Project**
2. Select **Maven Archetype**
3. Click **Add Archetype** and enter:
    - GroupId: `io.dropwizard.archetypes`
    - ArtifactId: `java-simple`
    - Version: `4.0.7`
4. Fill in your project details:
    - Name: `dropwizard-demo`
    - GroupId: `com.example`
    - ArtifactId: `dropwizard-demo`
5. Add properties (optional but recommended):
    - Key: `name`, Value: `DropwizardDemo`
    - Key: `package`, Value: `com.example.demo`
6. Click **Create**

## What the Archetype Creates

The archetype automatically generates:
- Complete project structure
- Sample REST API resource
- Configuration class
- Application class
- Health check
- Unit tests
- Sample YAML configuration
- Properly configured `pom.xml` with all dependencies

## Step 2: Verify the Generated Project

After generation, you'll have a structure like:

```
dropwizard-demo/
├── pom.xml
├── config.yml
├── src/
│   ├── main/
│   │   ├── java/com/example/demo/
│   │   │   ├── DropwizardDemoApplication.java
│   │   │   ├── DropwizardDemoConfiguration.java
│   │   │   ├── api/
│   │   │   ├── resources/
│   │   │   ├── health/
│   │   │   └── core/
│   │   └── resources/
│   │       └── banner.txt
│   └── test/
│       └── java/com/example/demo/
└── README.md
```

## Step 3: Update Configuration File

The generated `config.yml` may be minimal or missing server configuration. Update it with proper settings including database connection:

**Edit `config.yml` in your project root:**

```yaml
# Server configuration
server:
  applicationConnectors:
    - type: http
      port: 8080
  adminConnectors:
    - type: http
      port: 8081

# Database configuration
database:
  driverClass: org.postgresql.Driver
  user: ${DB_USER:-dropwizard}
  password: ${DB_PASSWORD:-dropwizard_dev_pass}
  url: jdbc:postgresql://${DB_HOST:-localhost}:${DB_PORT:-5432}/${DB_NAME:-dropwizard_dev}
  properties:
    charSet: UTF-8
  maxWaitForConnection: 1s
  validationQuery: "SELECT 1"
  minSize: 8
  maxSize: 32
  checkConnectionWhileIdle: true
  checkConnectionOnBorrow: true

# Logging configuration
logging:
  level: INFO
  loggers:
    com.example.demo: DEBUG
    org.hibernate.SQL: DEBUG
  appenders:
    - type: console
      threshold: ALL
      timeZone: UTC
      target: stdout
```

**Important:**
- Without proper server configuration, the application won't start correctly!
- Database connection uses environment variables (set in docker-compose.yml)
- When running locally without Docker, defaults to localhost:5432

### Configure Java 21 (Optional but Recommended)

The archetype may default to Java 17. To use Java 21, update your `pom.xml`:

Find these properties:
```xml
<maven.compiler.source>17</maven.compiler.source>
<maven.compiler.target>17</maven.compiler.target>
```

Change them to:
```xml
<maven.compiler.source>21</maven.compiler.source>
<maven.compiler.target>21</maven.compiler.target>
```

Or run this command:
```bash
sed -i 's/17/21/g' pom.xml
```

Verify Java 21 is installed:
```bash
java -version  # Should show 21.0.x
```

### Add Database Dependencies to pom.xml

Add these dependencies to your `pom.xml` inside the `<dependencies>` section:

```xml
<!-- PostgreSQL Driver -->
<dependency>
    <groupId>org.postgresql</groupId>
    <artifactId>postgresql</artifactId>
    <version>42.7.3</version>
</dependency>

<!-- Dropwizard JDBI3 for database access -->
<dependency>
    <groupId>io.dropwizard</groupId>
    <artifactId>dropwizard-jdbi3</artifactId>
    <version>${dropwizard.version}</version>
</dependency>

<!-- Dropwizard Migrations (optional but recommended) -->
<dependency>
    <groupId>io.dropwizard</groupId>
    <artifactId>dropwizard-migrations</artifactId>
    <version>${dropwizard.version}</version>
</dependency>
```

**What these add:**
- **postgresql**: JDBC driver for PostgreSQL
- **dropwizard-jdbi3**: Fluent SQL library for database operations
- **dropwizard-migrations**: Database migrations using Liquibase (optional)

## Step 4: Build the Project

```bash
cd dropwizard-demo
mvn clean package
```

This creates a fat JAR in `target/` directory.

## Step 5: Test Run Locally

```bash
java -jar target/dropwizard-demo-1.0-SNAPSHOT.jar server config.yml
```

Test the endpoint:
```bash
curl http://localhost:8080/hello-world
curl http://localhost:8081/healthcheck
```

## Step 6: Add Docker Configuration

Now let's containerize it!

### Create Dockerfile

Create a file named `Dockerfile` in your project root with three stages: builder, development, and production:

```mermaid
graph LR
    subgraph "Stage 1: Builder"
        B1[maven:3.9-temurin-21]
        B2[Copy pom.xml]
        B3[Download dependencies]
        B4[Copy src/]
        B5[mvn package]
        B6[JAR file created]
    end
    
    subgraph "Stage 2: Development"
        D1[maven:3.9-temurin-21]
        D2[Copy pom.xml & src]
        D3[Mount volumes]
        D4[Build & run on startup]
        D5[Debug enabled :5005]
    end
    
    subgraph "Stage 3: Production"
        P1[temurin:21-jre-alpine]
        P2[Copy JAR from builder]
        P3[Copy config.yml]
        P4[Optimized runtime]
        P5[Health checks]
    end
    
    B1-->B2-->B3-->B4-->B5-->B6
    D1-->D2-->D3-->D4-->D5
    B6-.->P2
    P1-->P2-->P3-->P4-->P5
    
    style D5 fill:#8B9DC3,stroke:#4A5F7F,color:#fff
    style P4 fill:#5B9BD5,stroke:#2E5C8A,color:#fff
```

**Dockerfile:**

```dockerfile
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
```

**What each stage does:**
- **builder**: Compiles your code and creates the JAR file
- **development**: Full Maven environment with source mounting for active development (config.yml is mounted, not copied, so you can edit it live). Runtime configuration like debugging is set in docker-compose.yml, not here.
- **production**: Minimal runtime image with only the JAR (smallest size)

### Create .dockerignore

Create `.dockerignore` to exclude unnecessary files:

```
target/
.idea/
*.iml
.git/
.gitignore
.DS_Store
*.md
.mvn/
init-db.sql
```

### Create Database Initialization Script (Optional)

Create `init-db.sql` in your project root for initial database setup:

```sql
-- Create tables for your application
-- This runs automatically when the database first starts

-- Example: Create a users table
CREATE TABLE IF NOT EXISTS users (
    id SERIAL PRIMARY KEY,
    username VARCHAR(255) NOT NULL UNIQUE,
    email VARCHAR(255) NOT NULL UNIQUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Example: Create an index
CREATE INDEX IF NOT EXISTS idx_users_username ON users(username);

-- Insert some test data
INSERT INTO users (username, email) VALUES 
    ('testuser1', 'test1@example.com'),
    ('testuser2', 'test2@example.com')
ON CONFLICT (username) DO NOTHING;
```

**Note:** This script runs once when the database container is created for the first time. The database data persists in the `postgres-data` volume.

### Create docker-compose.yml

For local development with live code editing, debugging, and PostgreSQL database:

```yaml
services:
  dropwizard-dev:
    build:
      context: .
      dockerfile: Dockerfile
      target: development  # Target the dev stage
    container_name: dropwizard-dev
    depends_on:
      postgres:
        condition: service_healthy
    volumes:
      - ./src:/app/src                # Mount source for live editing
      - ./config.yml:/app/config.yml  # Mount config
      - ~/.m2:/root/.m2               # Cache Maven dependencies
    ports:
      - "8080:8080"  # Application port
      - "8081:8081"  # Admin port
      - "5005:5005"  # Debug port
    environment:
      # JVM memory settings and remote debugging
      - JAVA_TOOL_OPTIONS=-Xmx512m -Xms256m -agentlib:jdwp=transport=dt_socket,server=y,suspend=n,address=*:5005
      # Database connection (available to application)
      - DB_HOST=postgres
      - DB_PORT=5432
      - DB_NAME=dropwizard_dev
      - DB_USER=dropwizard
      - DB_PASSWORD=dropwizard_dev_pass

  postgres:
    image: postgres:17-alpine
    container_name: dropwizard-postgres
    environment:
      - POSTGRES_DB=dropwizard_dev
      - POSTGRES_USER=dropwizard
      - POSTGRES_PASSWORD=dropwizard_dev_pass
    ports:
      - "5432:5432"  # Expose to host for database tools
    volumes:
      - postgres-data:/var/lib/postgresql/data
      - ./init-db.sql:/docker-entrypoint-initdb.d/init-db.sql  # Optional: init script
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U dropwizard -d dropwizard_dev"]
      interval: 10s
      timeout: 5s
      retries: 5

volumes:
  postgres-data:  # Persist database data
```

**Why debug config is here:**
- Runtime configuration belongs in docker-compose.yml, not Dockerfile
- Easy to enable/disable debugging without rebuilding image
- Can adjust memory and debug settings per environment
- Follows 12-factor app principles (config in environment)

**PostgreSQL setup:**
- Version 17 (latest stable)
- Data persisted in named volume `postgres-data`
- Health check ensures DB is ready before app starts
- Port exposed to host so you can use pgAdmin, DBeaver, etc.

**Startup order (important!):**
- The `depends_on` with `condition: service_healthy` ensures PostgreSQL is **fully ready** before the API starts
- Without this, your application would crash trying to connect to a database that isn't ready yet
- The health check polls PostgreSQL every 10s until it responds successfully
- Only then does `dropwizard-dev` container start building and running

**Note:** Docker Compose is for local development only. For production, you would build the production image and deploy it to your container orchestration platform (Kubernetes, ECS, etc.).

## Step 7: Build and Run with Docker

### Container Startup Order

When you run `docker-compose up`, here's what happens:

```mermaid
sequenceDiagram
    participant User
    participant Compose as Docker Compose
    participant PG as postgres Container
    participant DB as PostgreSQL
    participant App as dropwizard-dev Container
    participant Maven
    participant DW as Dropwizard App
    
    User->>Compose: docker-compose up
    Compose->>PG: Start postgres container
    PG->>DB: Initialize PostgreSQL
    
    alt First Time Startup
        DB->>DB: Run init-db.sql
    end
    
    DB->>DB: Start accepting connections
    
    loop Health Check (every 10s)
        Compose->>DB: pg_isready check
        DB-->>Compose: Not ready yet...
    end
    
    DB-->>Compose: ✓ Healthy!
    
    Note over Compose,App: depends_on condition met
    
    Compose->>App: Start dropwizard-dev container
    App->>Maven: mvn clean package
    Maven->>Maven: Build JAR
    Maven->>DW: java -jar app.jar
    DW->>DB: Test connection
    DB-->>DW: ✓ Connected
    DW->>DW: Start Jetty server
    
    Note over DW: ✓ Ready to accept requests!
    DW-->>User: Listening on :8080, :8081, :5005
```

**Key Points:**
- PostgreSQL starts first and must pass health checks
- Application waits until database is healthy
- Prevents "connection refused" errors
- When restarting app, database stays running

### Option A: Using docker-compose for Development (Recommended)

Docker Compose is perfect for local development with live code reloading:

```bash
# Build and start development container
docker-compose up --build

# Run in background
docker-compose up -d --build

# Stop and remove containers, networks, and volumes
docker-compose down -v

# Stop and remove everything including images
docker-compose down -v --rmi all

# View logs
docker-compose logs -f

# Restart after code changes
docker-compose restart
```

**Development workflow:**
1. Start the dev container: `docker-compose up`
2. Edit your code in IntelliJ (changes are automatically mounted)
3. Restart container to rebuild: `docker-compose restart`
4. Connect remote debugger to port 5005 (see IntelliJ setup below)

### Option B: Using Docker commands

#### For Development (testing the dev stage):

```bash
# Build development image
docker build --target development -t dropwizard-demo:dev .

# Run development container
docker run -d \
  --name dropwizard-dev \
  -p 8080:8080 \
  -p 8081:8081 \
  -p 5005:5005 \
  -v $(pwd)/src:/app/src \
  -v $(pwd)/config.yml:/app/config.yml \
  dropwizard-demo:dev
```

#### For Production (building the production image):

```bash
# Build production image
docker build --target production -t dropwizard-demo:prod .

# Run production container (for local testing)
docker run -d \
  --name dropwizard-prod \
  -p 8080:8080 \
  -p 8081:8081 \
  dropwizard-demo:prod

# Tag for registry (when ready to deploy)
docker tag dropwizard-demo:prod myregistry/dropwizard-demo:1.0.0
docker push myregistry/dropwizard-demo:1.0.0
```

**Note:** In production, you wouldn't use `docker run` directly. You'd deploy to:
- **Kubernetes** (using deployments/services)
- **AWS ECS/Fargate**
- **Google Cloud Run**
- **Azure Container Instances**
- **Docker Swarm**

### Common Commands:

```bash
# View logs
docker logs -f dropwizard-dev

# Stop and remove container
docker stop dropwizard-dev && docker rm dropwizard-dev

# Rebuild after Dockerfile changes
docker-compose up --build

# Clean up everything (containers, volumes, networks)
docker-compose down -v

# Nuclear option - remove everything including images
docker-compose down -v --rmi all

# Remove dangling images and build cache
docker system prune -a
```

### Cleanup Tips:

**Why containers aren't removed:**
- `docker-compose down` only stops and removes containers
- Add `-v` flag to also remove volumes: `docker-compose down -v`
- Add `--rmi all` to also remove images: `docker-compose down -v --rmi all`

**Regular cleanup routine:**
```bash
# After stopping development
docker-compose down -v

# Weekly cleanup of unused Docker resources
docker system prune -a --volumes
```

## Step 8: IntelliJ Docker Integration (GUI - No Command Line!)

IntelliJ IDEA provides excellent Docker integration that lets you build, run, and manage containers entirely through the GUI.

### Initial Docker Setup in IntelliJ

1. **Open Settings/Preferences**
    - Windows/Linux: `File → Settings → Build, Execution, Deployment → Docker`
    - Mac: `IntelliJ IDEA → Settings → Build, Execution, Deployment → Docker`

2. **Add Docker Connection**
    - Click the **+** button
    - Select **Unix socket** (for Ubuntu/Mac) or **Docker for Windows**
    - It should auto-detect: `unix:///var/run/docker.sock`
    - Click **OK**
    - You should see "Connection successful" ✅

3. **Open Services Panel**
    - `View → Tool Windows → Services` (or press `Alt+8` / `Cmd+8`)
    - You should now see **Docker** in the left panel

### Method 1: Run docker-compose from IntelliJ (Easiest for Development)

This is the best method for active development as it uses the dev configuration with volume mounts.

**Step-by-step:**

1. **Locate docker-compose.yml**
    - In your Project panel, find `docker-compose.yml` in the root

2. **Run Development Service**
    - Right-click on `docker-compose.yml`
    - Select **Run 'docker-compose.yml: Compose Deployment'**
    - IntelliJ will start the `dropwizard-dev` container

   *Or create a permanent configuration:*
    - Right-click `docker-compose.yml` → **Create 'docker-compose.yml'...**
    - In the dialog:
        - Name: `Dropwizard Dev`
        - Click **OK**
    - Now you can click the ▶️ (Run) button in the toolbar!

3. **View Running Container**
    - Open Services panel (`Alt+8` / `Cmd+8`)
    - Expand **Docker → [your connection] → Containers**
    - You'll see `dropwizard-dev` running
    - Double-click to see logs in real-time

4. **Control Your Container with GUI Buttons**
    - In Services panel, right-click the container:
        - **Stop** - Stop the container
        - **Restart** - Restart (useful after code changes!)
        - **Delete** - Remove the container
        - **View Logs** - Open logs in editor tab
        - **Exec** - Open terminal inside container
        - **Inspect** - View detailed container info

5. **Development Workflow**
    - Make changes to your code in IntelliJ
    - Right-click container → **Restart** to rebuild and reload
    - Or use the restart button in the Services panel toolbar

### Method 2: Run Dockerfile Directly (For Quick Testing)

**Step-by-step:**

1. **Right-click on Dockerfile**
    - In Project panel, find `Dockerfile`
    - Right-click → **Run 'Dockerfile'**

2. **Configure the Run**
    - IntelliJ will create a run configuration automatically
    - You can edit it by clicking the dropdown next to the ▶️ button → **Edit Configurations**

3. **Edit Configuration** (optional but recommended):
    - **Image tag**: `dropwizard-demo:dev`
    - **Container name**: `dropwizard-dev`
    - **Bind ports**:
        - Click **+** to add port mappings:
        - `8080:8080`
        - `8081:8081`
        - `5005:5005`
    - **Build options**:
        - Add `--target development` to build args to use dev stage
    - **Run options**:
        - Add volume mounts if needed

4. **Run with One Click**
    - Click the green ▶️ (Run) button
    - Container builds and starts
    - Logs appear automatically in the Run panel

### Method 3: Docker Run Configuration (Advanced)

**For Development with Docker Compose (Recommended):**

1. **Create New Docker Compose Configuration**
    - Click toolbar dropdown → **Edit Configurations**
    - Click **+** → **Docker → Docker Compose**
    - Name: `Dropwizard Dev`
    - Compose file(s): Select your `docker-compose.yml`
    - Click **OK**

**For Building Production Image (Testing only):**

1. **Create Dockerfile Configuration**
    - Click **+** → **Docker → Dockerfile**
    - Name: `Dropwizard Production Build`
    - Dockerfile: Select your `Dockerfile`
    - Image tag: `dropwizard-demo:prod`
    - Container name: `dropwizard-prod`
    - **Build options**: Add `--target production`
    - **Bind ports**: Add `8080:8080`, `8081:8081`
    - Click **OK**

2. **Run to Test Production Build**
    - This is only for local testing of the production image
    - In real production, you'd push to a registry and deploy to Kubernetes/ECS/etc.
    - Select configuration from dropdown
    - Click ▶️ (Run)

### Using the Services Panel (Your Control Center)

The Services panel is your Docker dashboard in IntelliJ:

**What you can do:**

1. **View All Containers**
    - Expand **Docker → [connection] → Containers**
    - See running (green) and stopped (gray) containers

2. **Container Actions** (right-click any container):
    - ▶️ **Start** - Start stopped container
    - ⏸️ **Stop** - Stop running container
    - 🔄 **Restart** - Restart (rebuilds and reloads)
    - 🗑️ **Delete** - Remove container
    - 📋 **View Logs** - See output logs
    - 💻 **Exec** - Open bash/sh terminal inside
    - 🔍 **Inspect** - View JSON details
    - 📊 **Stats** - View CPU/memory usage

3. **View Images**
    - Expand **Docker → [connection] → Images**
    - See all built images
    - Right-click to delete old images

4. **View Volumes**
    - Expand **Docker → [connection] → Volumes**
    - See Maven cache and other volumes

5. **One-Click Logs**
    - Double-click any container → logs open in editor
    - Logs auto-update in real-time
    - Can search/filter logs like any editor

### Remote Debugging from IntelliJ

Your dev container exposes port 5005 for debugging. Here's how to connect:

**Setup Remote Debugger:**

1. **Create Debug Configuration**
    - `Run → Edit Configurations`
    - Click **+** → **Remote JVM Debug**
    - Name: `Dropwizard Remote Debug`
    - Host: `localhost`
    - Port: `5005`
    - Click **OK**

2. **Set Breakpoints**
    - Click in the left margin of your code to add breakpoints (red dots)

3. **Start Debugging**
    - Make sure your dev container is running
    - Select `Dropwizard Remote Debug` from dropdown
    - Click 🐛 (Debug) button
    - You should see "Connected to the target VM"

4. **Debug as Normal**
    - Trigger your breakpoints by calling API endpoints
    - Step through code, inspect variables, etc.
    - All debugging features work exactly like local debugging!

### Quick Tips for IntelliJ + Docker

✅ **Pin the Services panel**: Keep it open on the side for easy access
✅ **Use toolbar buttons**: Faster than right-clicking
✅ **Save run configurations**: Create configs for dev, prod, and debug
✅ **Use keyboard shortcuts**:
- `Alt+8` / `Cmd+8`: Open Services panel
- `Shift+F10`: Run selected configuration
- `Shift+F9`: Debug selected configuration
  ✅ **Color coding**: Green = running, Gray = stopped, Red = error

## Step 9: Test the Dockerized Application

```bash
# Test the API
curl http://localhost:8080/hello-world

# Check health
curl http://localhost:8081/healthcheck

# View metrics
curl http://localhost:8081/metrics

# Pretty print JSON
curl -s http://localhost:8080/hello-world | jq
```

## Step 10: Development Workflow in Docker

### Docker Configuration Best Practices

**Why we separate Dockerfile and docker-compose.yml this way:**

```mermaid
graph TB
    subgraph "Dockerfile - Image Definition"
        DF1[Base Image]
        DF2[Dependencies]
        DF3[Build Steps]
        DF4[Exposed Ports]
        DF5[Default Command]
        DF1-->DF2-->DF3-->DF4-->DF5
    end
    
    subgraph "docker-compose.yml - Runtime Config"
        DC1[Volume Mounts]
        DC2[Environment Variables]
        DC3[Port Mappings]
        DC4[Service Dependencies]
        DC5[Networks]
        DC1-->DC2-->DC3-->DC4-->DC5
    end
    
    subgraph "Benefits"
        B1[✓ Same image, different configs]
        B2[✓ Change settings without rebuild]
        B3[✓ Environment-specific settings]
        B4[✓ Easy to override]
    end
    
    DF5-.->|Builds|Image[Docker Image]
    DC5-.->|Runs|Container[Running Container]
    Image-->Container
    Container-->B1
    Container-->B2
    Container-->B3
    Container-->B4
    
    style Image fill:#5B9BD5,stroke:#2E5C8A,color:#fff
    style Container fill:#70AD47,stroke:#4A7C2F,color:#fff
```

**Key principle:** Runtime configuration (like debugging, memory limits) belongs in docker-compose.yml, NOT in the Dockerfile. This allows you to:
- Change settings without rebuilding
- Use the same image in different environments
- Override settings easily for different scenarios

### Using IntelliJ with Docker for Active Development

```mermaid
flowchart TD
    Start([Start Development]) --> OpenIJ[Open IntelliJ]
    OpenIJ --> StartCompose[Services Panel<br/>Run docker-compose.yml]
    
    StartCompose --> WaitDB{PostgreSQL<br/>Healthy?}
    WaitDB -->|No| WaitDB
    WaitDB -->|Yes| StartApp[App Container Starts]
    
    StartApp --> Build[Maven builds JAR]
    Build --> Running[App Running]
    
    Running --> Edit[Edit Code in IntelliJ]
    Edit --> Restart[Services Panel<br/>Right-click → Restart]
    Restart --> Build
    
    Running --> Test[Test API<br/>localhost:8080]
    Test --> Works{Works?}
    Works -->|No| Debug[Set Breakpoints<br/>Remote Debug :5005]
    Debug --> Edit
    Works -->|Yes| Continue{More<br/>Changes?}
    Continue -->|Yes| Edit
    Continue -->|No| Done([Development Complete])
    
    Running --> ViewDB[Connect to DB<br/>pgAdmin/IntelliJ]
    ViewDB --> Query[Run SQL Queries]
    Query --> Continue
    
    style Running fill:#5B9BD5,stroke:#2E5C8A,color:#fff
    style Debug fill:#8B9DC3,stroke:#4A5F7F,color:#fff
    style Done fill:#70AD47,stroke:#4A7C2F,color:#fff
```

**The Complete Workflow:**

1. **Start Dev Container** (GUI)
    - Open Services panel (`Alt+8`)
    - Right-click `docker-compose.yml` → Run
    - Or use toolbar: Select `Dropwizard Dev` config → Click ▶️
    - **Note:** PostgreSQL starts first and waits until healthy before app starts

2. **Edit Your Code**
    - Make changes to any `.java` files in `src/`
    - Changes are automatically available in container (via volume mount)

3. **Rebuild and Restart** (GUI)
    - Open Services panel
    - Right-click `dropwizard-dev` container → **Restart**
    - Or use restart button in toolbar
    - Maven rebuilds and app restarts automatically
    - **Note:** PostgreSQL stays running (no need to restart it)

4. **Test Your Changes**
    - API is immediately available at `http://localhost:8080`
    - Check logs in Services panel (double-click container)
    - Database queries work immediately

5. **Debug if Needed**
    - Set breakpoints in IntelliJ
    - Run → Debug → Select `Dropwizard Remote Debug`
    - Trigger breakpoints by calling endpoints

**No Command Line Required!** Everything is done through IntelliJ's GUI.

### Quick Development Tips

**Fast Iteration:**
```
Edit code → Services panel → Right-click container → Restart → Test
```

**Viewing Logs:**
- Services panel → Double-click container → Logs open in editor
- Can search, filter, and scroll through logs
- Auto-updates in real-time

**Exec into Container:**
- Services panel → Right-click container → **Exec**
- Opens terminal inside container
- Useful for checking files, running commands

**Multiple Services:**
- Run both `dropwizard-dev` and a database container
- Control all from Services panel
- See all logs in one place

## Step 11: Working with PostgreSQL Database

### Database Connection Architecture

```mermaid
graph TB
    subgraph "Application Layer"
        Resource[REST Resource<br/>HelloWorldResource]
        Service[Business Logic]
        DAO[Data Access<br/>JDBI]
    end
    
    subgraph "Configuration"
        Config[config.yml<br/>DB credentials]
        Env[Environment Variables<br/>docker-compose.yml]
    end
    
    subgraph "Database Layer"
        Pool[Connection Pool<br/>HikariCP]
        JDBC[JDBC Driver<br/>PostgreSQL]
        PG[(PostgreSQL 17)]
    end
    
    subgraph "Host Tools"
        pgAdmin[pgAdmin]
        DBeaver[DBeaver]
        IntelliJ[IntelliJ DB Tools]
    end
    
    Resource -->|Uses| Service
    Service -->|Queries| DAO
    Env -.->|Injects| Config
    Config -->|Configures| DAO
    DAO -->|Gets Connection| Pool
    Pool -->|Uses| JDBC
    JDBC -->|SQL| PG
    
    pgAdmin -->|Direct Connection| PG
    DBeaver -->|Direct Connection| PG
    IntelliJ -->|Direct Connection| PG
    
    style PG fill:#336791,stroke:#1A3A5C,color:#fff
    style DAO fill:#5B9BD5,stroke:#2E5C8A,color:#fff
    style Config fill:#8B9DC3,stroke:#4A5F7F,color:#fff
```

### Connecting to the Database from Your Application

Update your `DropwizardDemoConfiguration.java` to include database configuration:

```java
package com.example.demo;

import io.dropwizard.core.Configuration;
import io.dropwizard.db.DataSourceFactory;
import com.fasterxml.jackson.annotation.JsonProperty;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotNull;

public class DropwizardDemoConfiguration extends Configuration {
    
    @Valid
    @NotNull
    private DataSourceFactory database = new DataSourceFactory();

    @JsonProperty("database")
    public DataSourceFactory getDataSourceFactory() {
        return database;
    }

    @JsonProperty("database")
    public void setDataSourceFactory(DataSourceFactory database) {
        this.database = database;
    }
}
```

Update your `DropwizardDemoApplication.java` to initialize the database:

```java
package com.example.demo;

import com.example.demo.resources.HelloWorldResource;
import io.dropwizard.core.Application;
import io.dropwizard.core.setup.Bootstrap;
import io.dropwizard.core.setup.Environment;
import io.dropwizard.jdbi3.JdbiFactory;
import org.jdbi.v3.core.Jdbi;

public class DropwizardDemoApplication extends Application<DropwizardDemoConfiguration> {

    public static void main(final String[] args) throws Exception {
        new DropwizardDemoApplication().run(args);
    }

    @Override
    public String getName() {
        return "DropwizardDemo";
    }

    @Override
    public void initialize(final Bootstrap<DropwizardDemoConfiguration> bootstrap) {
        // TODO: application initialization
    }

    @Override
    public void run(DropwizardDemoConfiguration configuration, Environment environment) {
        // Initialize JDBI
        final JdbiFactory factory = new JdbiFactory();
        final Jdbi jdbi = factory.build(environment, configuration.getDataSourceFactory(), "postgresql");
        
        // Register resources
        final HelloWorldResource resource = new HelloWorldResource();
        environment.jersey().register(resource);
    }
}
```

### Accessing the Database Directly

**From your host machine:**

```bash
# Using psql
psql -h localhost -p 5432 -U dropwizard -d dropwizard_dev
# Password: dropwizard_dev_pass

# List tables
\dt

# Query data
SELECT * FROM users;
```

**Using a GUI tool (pgAdmin, DBeaver, DataGrip):**
- Host: `localhost`
- Port: `5432`
- Database: `dropwizard_dev`
- Username: `dropwizard`
- Password: `dropwizard_dev_pass`

**From inside the Docker container:**

```bash
# Exec into postgres container
docker exec -it dropwizard-postgres psql -U dropwizard -d dropwizard_dev

# Or via IntelliJ Services panel
# Right-click dropwizard-postgres → Exec → Run: psql -U dropwizard -d dropwizard_dev
```

### Database Management Commands

```bash
# Start just the database
docker-compose up -d postgres

# Stop everything and remove volumes (DELETES ALL DATA)
docker-compose down -v

# Stop without removing data
docker-compose down

# View database logs
docker-compose logs -f postgres

# Backup database
docker exec dropwizard-postgres pg_dump -U dropwizard dropwizard_dev > backup.sql

# Restore database
docker exec -i dropwizard-postgres psql -U dropwizard -d dropwizard_dev < backup.sql
```

### IntelliJ Database Tools Integration

IntelliJ Ultimate has built-in database tools:

1. **Open Database Tool Window**
    - View → Tool Windows → Database

2. **Add PostgreSQL Data Source**
    - Click **+** → Data Source → PostgreSQL
    - Host: `localhost`
    - Port: `5432`
    - Database: `dropwizard_dev`
    - User: `dropwizard`
    - Password: `dropwizard_dev_pass`
    - Test Connection → OK

3. **Features You Get**
    - Browse tables and data
    - Run SQL queries in console
    - Visual query builder
    - Export data
    - Generate code from database schema

## Step 12: Troubleshooting

### Maven build fails
- Ensure Java 21+ is installed: `java -version`
- Clear Maven cache: `mvn clean`

### Docker build fails
- Check Docker is running: `docker info`
- Ensure you have internet connection (for downloading dependencies)

### Port conflicts
- Change ports in `docker-compose.yml` if 8080/8081/5432 are in use
- Or stop conflicting services: `docker ps` to find them

### Container won't start
- Check logs: `docker logs dropwizard-demo`
- Verify config.yml is correct
- Ensure JAR was built successfully

### Database connection fails
- Check postgres is running: `docker-compose ps`
- Check postgres logs: `docker-compose logs postgres`
- Verify database credentials match in config.yml and docker-compose.yml
- Ensure application waits for database (we use `depends_on` with health check)
- Test connection manually: `psql -h localhost -p 5432 -U dropwizard -d dropwizard_dev`

### Data persists after restart
- This is normal! Data is stored in the `postgres-data` volume
- To start fresh: `docker-compose down -v` (removes volumes)

## Next Steps

### Add Database Support
- Add PostgreSQL service to docker-compose.yml
- Add Dropwizard JDBI dependency
- Configure database connection in config.yml

### Add More Features
- Implement CRUD operations
- Add authentication/authorization
- Integrate with other services
- Add monitoring and logging

### Production Considerations
- Use specific image tags (not `latest`)
- Configure proper health checks
- Set up container orchestration (Kubernetes)
- Implement proper logging strategy
- Configure resource limits
- Use secrets management for sensitive data

## Useful Commands

```bash
# Maven
mvn clean install          # Build project
mvn dependency:tree        # View dependencies
mvn versions:display-plugin-updates  # Check for updates

# Docker
docker ps                  # List running containers
docker images              # List images
docker system prune -a     # Clean up unused images/containers
docker stats               # View resource usage
docker exec -it <container> sh  # Enter container shell

# Docker Compose
docker-compose ps          # List services
docker-compose build       # Build images
docker-compose restart     # Restart services
docker-compose down -v     # Stop and remove volumes
```

## Resources

- [Dropwizard Documentation](https://www.dropwizard.io/)
- [Docker Documentation](https://docs.docker.com/)
- [Maven Archetypes](https://maven.apache.org/archetype/index.html)
- [IntelliJ Docker Integration](https://www.jetbrains.com/help/idea/docker.html)