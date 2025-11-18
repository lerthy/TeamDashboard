# Team Project Dashboard API

Node.js/Express backend API for the Team Project Dashboard application.

## Features

- JWT-based authentication
- Project management (CRUD operations)
- Task management (create, update, delete)
- Redis caching for performance
- PostgreSQL database with Prisma ORM
- Docker containerization

## Prerequisites//

- Node.js 20+
- PostgreSQL 16+
- Redis 7+
- Docker and Docker Compose (for containerized deployment)

## Local Development

### 1. Install Dependencies

```bash
npm install
```

### 2. Set Up Environment Variables

Copy `.env.example` to `.env` and update the values:

```bash
cp .env.example .env
```

Update the following variables:
- `DATABASE_URL`: PostgreSQL connection string
- `REDIS_URL`: Redis connection string
- `JWT_SECRET`: Secret key for JWT tokens (use a strong random string in production)
- `PORT`: Server port (default: 5002)

### 3. Set Up Database

Generate Prisma Client:

```bash
npm run prisma:generate
```

Run database migrations:

```bash
npm run prisma:migrate
```

### 4. Start the Server

Development mode (with auto-reload):

```bash
npm run dev
```

Production mode:

```bash
npm start
```

The API will be available at `http://localhost:5002`

## API Endpoints

### Health Check

- `GET /health` - Returns "API OK"
- `GET /api/health` - Returns "API OK"

### Authentication

- `POST /api/auth/signup` - Create a new user account
  - Body: `{ name, email, password }`
- `POST /api/auth/login` - Login user
  - Body: `{ email, password }`
- `POST /api/auth/logout` - Logout user (requires auth)
- `GET /api/auth/me` - Get current user (requires auth)

### Projects

All project endpoints require authentication.

- `GET /api/projects` - Get all projects for the current user
- `GET /api/projects/:id` - Get project details with tasks
- `POST /api/projects` - Create a new project
  - Body: `{ name, description? }`
- `DELETE /api/projects/:id` - Delete a project (owner only)

### Tasks

All task endpoints require authentication.

- `POST /api/projects/:id/tasks` - Create a task in a project
  - Body: `{ title, description?, status?, assigneeId? }`
- `PATCH /api/tasks/:id` - Update a task
  - Body: `{ title?, description?, status?, assigneeId? }`
- `DELETE /api/tasks/:id` - Delete a task

## Database Schema

The database schema is defined in `prisma/schema.prisma`. Key models:

- **User**: User accounts with authentication
- **Project**: Projects created by users
- **ProjectMember**: Many-to-many relationship between users and projects
- **Task**: Tasks belonging to projects

## Docker Deployment

### Using Docker Compose

From the project root:

```bash
docker-compose up --build
```

The API will be available at `http://localhost:5002`

### Building the Docker Image

```bash
cd api
docker build -t team-dashboard-api .
docker run -p 5002:5002 team-dashboard-api
```

## Environment Variables

| Variable | Description | Default |
|----------|-------------|---------|
| `PORT` | Server port | `5002` |
| `NODE_ENV` | Environment | `development` |
| `DATABASE_URL` | PostgreSQL connection string | - |
| `REDIS_URL` | Redis connection string | `redis://cache:6379` |
| `JWT_SECRET` | JWT signing secret | - |
| `JWT_EXPIRES_IN` | JWT expiration time | `7d` |
| `CORS_ORIGIN` | CORS allowed origin | `http://localhost:5001` |

## Project Structure

```
api/
├── src/
│   ├── config/          # Database and Redis configuration
│   ├── controllers/     # Request handlers
│   ├── middleware/      # Auth, error handling, logging
│   ├── routes/          # API routes
│   ├── utils/           # Utilities (JWT, etc.)
│   └── server.js        # Main server file
├── prisma/
│   └── schema.prisma    # Database schema
├── Dockerfile
└── package.json
```

## Redis Caching

The API uses Redis to cache the projects list for 5 minutes. Cache keys:
- `projects:user:{userId}` - Cached projects list for a user

Cache is automatically invalidated when:
- A project is created
- A project is deleted
- A task is created, updated, or deleted

## Error Handling

The API includes comprehensive error handling:
- Validation errors (400)
- Authentication errors (401)
- Authorization errors (403)
- Not found errors (404)
- Conflict errors (409)
- Server errors (500)

All errors are logged to the console and will be integrated with CloudWatch in production.

## Logging

All requests are logged with:
- HTTP method
- Request path
- Response status code
- Response time

Errors are logged with full stack traces in development mode.

## Security

- Passwords are hashed using bcrypt
- JWT tokens for authentication
- CORS configured for frontend origin
- Input validation on all endpoints
- SQL injection protection via Prisma ORM

