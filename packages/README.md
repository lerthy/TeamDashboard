# Team Project Dashboard

A full-stack application for team project management with task tracking, team collaboration, and resource management.

## Architecture

The system consists of four main services:

- **Frontend (web)**: React application with Material UI
- **Backend (api)**: Node.js/Express API server with Prisma ORM
- **Database (db)**: PostgreSQL database
- **Cache (cache)**: Redis cache

## Quick Start

### Using Docker Compose (Recommended)//

1. Clone the repository:
   ```bash
   git clone <repository-url>
   cd TeamProjectDashboard
   ```

2. Set up environment variables:
   ```bash
   # Copy .env.example to .env and update with your values
   cp .env.example .env
   # Edit .env with your actual configuration values
   ```

3. Start all services:
   ```bash
   docker-compose up --build
   ```

4. Run database migrations:
   ```bash
   docker-compose exec api npx prisma migrate dev
   ```

5. Access the application:
   - Frontend: http://localhost:5001
   - Backend API: http://localhost:5002
   - API Health: http://localhost:5002/health

## Frontend Setup

### Prerequisites

- Node.js 20+ and npm
- Docker and Docker Compose (for containerized deployment)

### Local Development

1. Navigate to the web directory:
   ```bash
   cd web
   ```

2. Install dependencies:
   ```bash
   npm install
   ```

3. Create a `.env` file (copy from `.env.example`):
   ```bash
   cp .env.example .env
   ```

4. Update `.env` with your API URL:
   ```
   VITE_API_URL=http://localhost:5002
   ```

5. Start the development server:
   ```bash
   npm run dev
   ```

   The app will be available at `http://localhost:5173`

### Building for Production

```bash
npm run build
```

The production build will be in the `dist` directory.

### Docker Deployment

#### Using Docker Compose (Recommended)

From the project root:

```bash
docker-compose up --build
```

The frontend will be available at `http://localhost:5001`

#### Building the Docker Image

```bash
cd web
docker build -t team-dashboard-web .
docker run -p 5001:80 team-dashboard-web
```

### Environment Variables

- `VITE_API_URL`: Base URL for the backend API (default: `http://localhost:5002`)

## Project Structure

```
web/
├── src/
│   ├── components/        # Reusable components
│   │   ├── Layout/        # Navbar, Sidebar, MainLayout
│   │   └── ProtectedRoute.jsx
│   ├── contexts/          # React contexts (Auth)
│   ├── pages/             # Page components
│   │   ├── Login.jsx
│   │   ├── Signup.jsx
│   │   ├── Dashboard.jsx
│   │   ├── ProjectDetails.jsx
│   │   ├── Team.jsx
│   │   └── Health.jsx
│   ├── services/          # API service layer
│   ├── utils/             # Utilities (theme, etc.)
│   ├── App.jsx            # Main app component with routing
│   └── main.jsx           # Entry point
├── public/                # Static assets
├── Dockerfile             # Docker configuration
├── nginx.conf             # Nginx configuration
└── package.json
```

## Features

### Pages

- **Login/Signup**: User authentication
- **Dashboard**: Overview of all projects with progress tracking
- **Project Details**: View and manage tasks for a specific project
- **Team**: View team members

### API Integration

The frontend is configured to make API calls to `/api/*` endpoints. The API service layer is set up in `src/services/api.js` with the following endpoints:

- **Auth**: `/api/auth/login`, `/api/auth/signup`, `/api/auth/logout`, `/api/auth/me`
- **Projects**: `/api/projects`, `/api/projects/:id`
- **Tasks**: `/api/projects/:id/tasks`
- **Team**: `/api/projects/:id/team`

### Health Check

The `/health` endpoint returns "Frontend OK" and is configured for Docker health checks.

## Technologies

- **React 19**: UI framework
- **Vite**: Build tool and dev server
- **Material UI**: Component library
- **React Router**: Client-side routing
- **Axios**: HTTP client
- **Nginx**: Production web server (Docker)

## Backend Setup

See [api/README.md](api/README.md) for detailed backend documentation.

### Quick Backend Start

```bash
cd api
npm install
cp .env.example .env
# Update .env with your configuration
npx prisma generate
npx prisma migrate dev
npm run dev
```

## Development Notes

- The frontend connects to the backend API at the URL specified in `VITE_API_URL`
- Authentication tokens are stored in localStorage
- Protected routes require authentication
- All services are containerized and ready for deployment

## API Endpoints

### Authentication
- `POST /api/auth/signup` - Create account
- `POST /api/auth/login` - Login
- `POST /api/auth/logout` - Logout
- `GET /api/auth/me` - Get current user

### Projects
- `GET /api/projects` - List all projects
- `GET /api/projects/:id` - Get project details
- `POST /api/projects` - Create project
- `DELETE /api/projects/:id` - Delete project

### Tasks
- `GET /api/projects/:id/tasks` - Get tasks for a project
- `POST /api/projects/:id/tasks` - Create task
- `PATCH /api/tasks/:id` - Update task
- `DELETE /api/tasks/:id` - Delete task

## Deployment

The application is designed to be deployed on AWS ECS Fargate. All services are containerized and can be deployed independently or together using Docker Compose.
