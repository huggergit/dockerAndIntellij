# DropwizardDemo

A Dropwizard REST API application with PostgreSQL database support, configured for development in Docker with IntelliJ IDEA.

## Quick Start

### Prerequisites

- Java 21+
- Maven 3.9+
- Docker and Docker Compose
- IntelliJ IDEA 2021.1+ (with Docker plugin enabled)

### Getting Started

For a comprehensive setup guide, see [Introduction to Docker in IntelliJ](docs/Introduction_to_Docker_in_Intellij.md).

## Running the Application

### Option 1: With IntelliJ + Docker (Recommended)

**This is the best way to develop - everything through the GUI, no command line needed!**

1. **Open the project in IntelliJ IDEA**

2. **Start the development environment:**
    - Open Services panel: `View → Tool Windows → Services` (or `Alt+8` / `Cmd+8`)
    - Locate `docker-compose.yml` in the Docker section
    - Right-click `docker-compose.yml` → **Run**
    - IntelliJ builds and starts both the app and PostgreSQL automatically

3. **Monitor your containers:**
    - In Services panel, expand Docker → Containers
    - See `dropwizard-dev` and `dropwizard-postgres` running
    - Double-click any container to view real-time logs

4. **After making code changes:**
    - In Services panel, right-click `dropwizard-dev` container
    - Click **Restart**
    - Maven rebuilds and app restarts automatically

5. **Debug your code:**
    - Set breakpoints in your Java code
    - `Run → Edit Configurations → + → Remote JVM Debug`
    - Host: `localhost`, Port: `5005`
    - Click the Debug button (🐛)
    - Your breakpoints work just like local debugging!

**Ports:**
- Application API: http://localhost:8080
- Admin/Health: http://localhost:8081
- Remote Debug: localhost:5005
- PostgreSQL: localhost:5432

See the [full IntelliJ setup guide](docs/Introduction_to_Docker_in_Intellij.md) for detailed instructions with screenshots.

### Option 2: Command Line (Alternative)

If you prefer the command line:

```bash
docker-compose up --build
```

After code changes:
```bash
docker-compose restart
```

Stop everything:
```bash
docker-compose down
```

### Option 3: Local Development (Without Docker)

Only use this if you can't use Docker:

1. **Build the application:**
   ```bash
   mvn clean package
   ```

2. **Start application:**
   ```bash
   java -jar target/dropwizard-demo-1.0-SNAPSHOT.jar server config.yml
   ```

3. **Access the application:**
    - API: http://localhost:8080
    - Admin: http://localhost:8081

## Endpoints

### Application Endpoints

- **Hello World**: `GET http://localhost:8080/hello-world`
  ```bash
  curl http://localhost:8080/hello-world
  ```

### Admin Endpoints

- **Health Check**: `GET http://localhost:8081/healthcheck`
  ```bash
  curl http://localhost:8081/healthcheck
  ```

- **Metrics**: `GET http://localhost:8081/metrics`
  ```bash
  curl http://localhost:8081/metrics
  ```

- **Thread Dump**: `GET http://localhost:8081/threads`

## Database Access

### Connection Details

When running with Docker Compose:
- **Host**: `localhost`
- **Port**: `5432`
- **Database**: `dropwizard_dev`
- **Username**: `dropwizard`
- **Password**: `dropwizard_dev_pass`

### Connect with psql

```bash
psql -h localhost -p 5432 -U dropwizard -d dropwizard_dev
```

### Connect with GUI Tools

Configure pgAdmin, DBeaver, or IntelliJ Database Tools with the connection details above.

## Development Workflow

### The IntelliJ GUI Way (Recommended - No Terminal Needed!)

**Complete development cycle using only IntelliJ buttons and panels:**

1. **Start Development:**
    - Services panel → Right-click `docker-compose.yml` → Run
    - Watch containers start in real-time
    - ✓ PostgreSQL starts first, then your app

2. **Write Code:**
    - Edit any `.java` files in IntelliJ
    - Changes are automatically available in container (volume mounted)
    - IntelliJ's autocomplete, refactoring, etc. all work normally

3. **Test Changes:**
    - Services panel → Right-click `dropwizard-dev` → **Restart**
    - Or click the Restart button (🔄) in the toolbar
    - Watch logs in real-time to see Maven rebuild
    - Test your API at http://localhost:8080

4. **Debug Issues:**
    - Set breakpoints by clicking left margin (red dot appears)
    - Run → Debug → Select your Remote Debug configuration
    - Call your API endpoint
    - IntelliJ pauses at breakpoints, inspect variables, step through code
    - All debugging features work exactly like local development!

5. **Check Database:**
    - Services panel → Right-click `dropwizard-postgres` → Exec
    - Or use IntelliJ's Database Tools
    - View → Tool Windows → Database
    - Add data source with credentials from docker-compose.yml
    - Browse tables, run queries, all in IntelliJ

6. **View Logs:**
    - Services panel → Double-click any container
    - Logs open in editor tab with search, filtering
    - Auto-updates in real-time

7. **Stop Development:**
    - Services panel → Right-click `dropwizard-dev` → Stop
    - Or stop all: Right-click docker-compose → Down

**Everything through buttons and right-click menus - no terminal commands required!**

### Command Line Alternative

If you prefer terminal commands:

1. **Start the environment:**
   ```bash
   docker-compose up
   ```

2. **Edit your code in IntelliJ** - changes are automatically mounted

3. **Restart to rebuild:**
   ```bash
   docker-compose restart
   ```
   Or from IntelliJ Services panel: Right-click `dropwizard-dev` → Restart

4. **Debug remotely:**
    - Configure Remote JVM Debug in IntelliJ
    - Host: `localhost`, Port: `5005`
    - Set breakpoints and debug normally

### Stop the Environment

```bash
# Stop and remove containers
docker-compose down

# Stop and remove containers + volumes (cleans database)
docker-compose down -v
```

## Project Structure

```
dropwizard-demo/
├── docs/
│   └── Introduction_to_Docker_in_Intellij.md  # Full setup guide
├── src/
│   ├── main/
│   │   ├── java/com/example/demo/
│   │   │   ├── DropwizardDemoApplication.java
│   │   │   ├── DropwizardDemoConfiguration.java
│   │   │   ├── api/
│   │   │   │   └── HelloWorldResponse.java
│   │   │   └── resources/
│   │   │       └── HelloWorldResource.java
│   │   └── resources/
│   └── test/
├── config.yml                 # Application configuration
├── docker-compose.yml         # Docker development environment
├── Dockerfile                 # Multi-stage build (dev + prod)
├── init-db.sql               # Database initialization script
├── pom.xml                   # Maven dependencies
└── README.md                 # This file
```

## Technologies Used

- **Dropwizard 4.0.7** - REST framework
- **Java 21** - Programming language
- **PostgreSQL 17** - Database
- **JDBI3** - Database access layer
- **Maven** - Build tool
- **Docker & Docker Compose** - Containerization
- **IntelliJ IDEA** - IDE

## Troubleshooting

### Application won't start
- Check logs: `docker-compose logs -f dropwizard-dev`
- Verify PostgreSQL is healthy: `docker-compose ps`
- Ensure ports 8080, 8081, 5005, 5432 are not in use

### Database connection fails
- Check PostgreSQL logs: `docker-compose logs postgres`
- Verify credentials in `config.yml` match `docker-compose.yml`
- Test connection: `psql -h localhost -p 5432 -U dropwizard -d dropwizard_dev`

### Port conflicts
- Change ports in `docker-compose.yml`
- Or stop conflicting services: `docker ps`

### Clean start (reset everything)
```bash
docker-compose down -v
docker-compose up --build
```

## Documentation

For detailed setup instructions, Docker configuration, IntelliJ integration, and best practices, see:

**[Introduction to Docker in IntelliJ](docs/Introduction_to_Docker_in_Intellij.md)**
