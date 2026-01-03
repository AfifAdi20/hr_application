# HR Backend (Node.js)

## Setup

1. Copy env

```bash
cp .env.example .env
```

2. Install deps

```bash
npm install
```

3. Run

```bash
npm run dev
```

Server: `http://localhost:3001`

## Endpoints

- `GET /health`
- `POST /api/auth/register`
- `POST /api/auth/login`
- `GET /api/employees` (auth)
- `GET /api/employees/:id` (auth)
- `PUT /api/employees/:id` (auth)
- `GET /api/requests?status=Pending|Approved|Rejected` (auth)
- `POST /api/requests` (auth)
- `PATCH /api/requests/:id/status` (auth)
- `DELETE /api/requests/:id` (auth)
