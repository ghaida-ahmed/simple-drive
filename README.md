# Simple Drive

A REST API built with Ruby on Rails for storing and retrieving files using three configurable storage backends: local file system, database, and S3-compatible storage.

## Tech Stack

- Ruby on Rails
- PostgreSQL
- Docker
- MinIO

## Features

- Store and retrieve binary data.
- Configurable storage backends.
- Base64 validation.
- Bearer token authentication.
- Unit and integration tests.

## Setup

```bash
bundle install
cp .env.example .env
docker compose up -d
bin/rails db:prepare
bin/rails server
```

Configure the environment variables in `.env` before running the application.

## Storage Backends

Set `STORAGE_BACKEND` in `.env` to one of the following:

- `local`
- `database`
- `s3`

For S3 storage, configure the credentials and bucket settings in `.env` and run `bin/rails s3:create_bucket`.

## API Endpoints

| Method | Endpoint | Description |
|---|---|---|
| POST | `/v1/blobs` | Store a blob |
| GET | `/v1/blobs/:id` | Retrieve a blob |

All requests require Bearer token authentication.

### Request Example

```json
{
  "id": "hello",
  "data": "SGVsbG8="
}
```

### Response Example

```json
{
  "id": "hello",
  "data": "SGVsbG8=",
  "size": "5",
  "created_at": "2026-12-06T13:59:22Z"
}
```

## Testing

```bash
bin/rails test
```

S3 integration tests require a running MinIO instance. S3 compatibility has been tested with MinIO only.
