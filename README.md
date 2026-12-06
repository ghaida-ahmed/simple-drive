# Simple Drive

A Ruby on Rails REST API for storing and retrieving binary objects (blobs). Clients upload Base64-encoded data under a unique string ID and read it back by that ID. The bytes can be stored on the local file system, in PostgreSQL, or in S3-compatible storage. The backend is selected through configuration.

Blob metadata (ID, size, backend, timestamps) is kept in the `blobs` table, separate from the stored bytes. `BlobService` handles validation and metadata, and calls the adapter returned by `Storage.current`. Adapters store data under `SHA-256(id)`, so client IDs are never used as file paths or S3 keys.

## Prerequisites

- Ruby 3.4.13
- PostgreSQL. A `docker-compose.yml` is included, so this needs Docker.
- MinIO or another S3-compatible service. Only needed for the S3 backend and its tests.

## Setup

```bash
bundle install
cp .env.example .env        # then set API_TOKEN
docker compose up -d        # start PostgreSQL
bin/rails db:prepare
bin/rails server            # http://localhost:3000
```

All settings are environment variables, listed with placeholder values in `.env.example`.

## Storage backends

Set `STORAGE_BACKEND` in `.env` and restart the server:

| Value | Storage | Settings |
|---|---|---|
| `local` (default) | Files under a directory | `LOCAL_STORAGE_PATH` |
| `database` | `blob_payloads` table in PostgreSQL | none |
| `s3` | S3-compatible bucket over HTTP, signed with AWS Signature V4 (no AWS SDK) | `S3_ENDPOINT`, `S3_REGION`, `S3_BUCKET`, `S3_ACCESS_KEY`, `S3_SECRET_KEY` |

To run MinIO locally for the S3 backend, use credentials that match `.env`:

```bash
MINIO_ROOT_USER=minioadmin MINIO_ROOT_PASSWORD=minioadmin-dummy-secret \
  minio server ~/minio-data --address :9000 --console-address :9001
bin/rails s3:create_bucket
```

## API

Every request needs the token from `API_TOKEN`:

```
Authorization: Bearer <API_TOKEN>
```

### Store a blob

```bash
curl -X POST http://localhost:3000/v1/blobs \
  -H "Authorization: Bearer <API_TOKEN>" \
  -H "Content-Type: application/json" \
  -d '{"id":"hello","data":"SGVsbG8="}'
```

```json
{"id":"hello","size":"5","created_at":"2026-12-06T13:59:22Z"}
```

### Retrieve a blob

```bash
curl http://localhost:3000/v1/blobs/hello \
  -H "Authorization: Bearer <API_TOKEN>"
```

```json
{"id":"hello","data":"SGVsbG8=","size":"5","created_at":"2026-12-06T13:59:22Z"}
```

- `size` is the decoded size in bytes.
- `created_at` is in UTC.
- `data` must be strict Base64: padding is required and whitespace is not allowed.
- IDs may contain slashes and dots, such as `photos/2026/cat.png`.

### Status codes

Errors are returned as `{"error": "<message>"}`.

| Status | Meaning |
|---|---|
| `201` | Blob stored |
| `200` | Blob returned |
| `400` | Invalid JSON, ID or Base64 data |
| `401` | Missing or invalid Bearer token |
| `404` | Blob not found |
| `409` | ID already exists |
| `502` | Storage backend error |

## Tests

```bash
bin/rails test
```

The API tests run once for each storage backend. The S3 tests make real requests to MinIO at `http://localhost:9000` and are skipped when MinIO is not running. Start MinIO as shown above to include them. The `simple-drive-test` bucket is created automatically.

## Limitations

- **S3 support:**
  - Tested with MinIO only, not AWS S3.
  - Only path-style URLs and static access keys are supported.
- **Memory:** blobs are processed in memory, without streaming.
- **Switching backends:** existing blobs are not migrated.
- **FTP:** the optional FTP backend is not implemented.
