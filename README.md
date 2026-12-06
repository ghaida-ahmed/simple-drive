# Simple Drive

A Ruby on Rails REST API for storing and retrieving binary objects (blobs). Clients upload Base64-encoded data under a unique string ID and read it back by that ID. The bytes are stored in one of three interchangeable backends, selected through configuration:

- Local file system
- Database (PostgreSQL, in a table separate from the metadata)
- S3-compatible object storage (AWS S3, MinIO), accessed over plain HTTP with a hand-written AWS Signature V4 implementation

## Technologies

- Ruby 3.4, Rails 8.1 (API-only mode)
- PostgreSQL 16
- Minitest
- `Net::HTTP` and `OpenSSL` from the Ruby standard library for S3. No AWS SDK or S3 gem is used.
- Docker Compose for local PostgreSQL, and MinIO for local S3 testing

## Architecture

```
HTTP request
  -> ApplicationController   Bearer token authentication
  -> V1::BlobsController     request parsing and JSON responses
  -> BlobService             validation, Base64 decoding, metadata
  -> Storage.current         LocalAdapter | DatabaseAdapter | S3Adapter
```

- **Metadata** is stored in the `blobs` table: `blob_id`, `size`, `storage_backend` and timestamps. This table never holds file contents.
- **Storage adapters** share one interface:
  - `write(key, bytes)`
  - `read(key)`, which raises `Storage::NotFound` when the key is missing

  `Storage.current` builds the adapter named in `STORAGE_BACKEND`. The controller and the service never refer to a concrete adapter.
- **Storage keys** are `SHA-256(id)`, not the client's ID. IDs are treated as opaque strings, so an ID such as `../../etc/passwd` or `photos/2026/cat.png` never becomes a file path or an S3 key.
- **Consistency.** The metadata insert and the adapter write run in one database transaction. If the write fails, the metadata row is rolled back.

| Backend | Where the bytes go | Code |
|---|---|---|
| `local` | `<LOCAL_STORAGE_PATH>/<first 2 hex chars>/<sha256>` | `app/services/storage/local_adapter.rb` |
| `database` | `blob_payloads` table (`bytea` column) | `app/services/storage/database_adapter.rb` |
| `s3` | `PUT`/`GET /<bucket>/<sha256>` (path-style URL) | `app/services/storage/s3_adapter.rb`, `s3_signer.rb` |

## Prerequisites

- macOS with [Homebrew](https://brew.sh)
- Docker Desktop, for PostgreSQL
- Ruby 3.4.13 (the version in `.ruby-version`). Install it with rbenv:

```bash
brew install rbenv ruby-build libyaml
```

```bash
rbenv install 3.4.13
```

```bash
eval "$(rbenv init - zsh)"
```

- MinIO, only for the `s3` backend:

```bash
brew install minio
```

## Installation and setup

```bash
git clone https://github.com/ghaida-ahmed/simple-drive.git
```

```bash
cd simple-drive
```

```bash
bundle install
```

```bash
cp .env.example .env
```

Then edit `.env` and set `API_TOKEN` to a long random value.

### Database

Start PostgreSQL:

```bash
docker compose up -d
```

Create the development and test databases and run the migrations:

```bash
bin/rails db:prepare
```

The connection settings in `config/database.yml` are read from the `DB_*` variables. Their defaults match `docker-compose.yml`.

## Environment variables

In development and test, the variables are loaded from `.env` by the `dotenv` gem.

| Variable | Used by | Example |
|---|---|---|
| `API_TOKEN` | authentication | `change-me-to-a-long-random-string` |
| `STORAGE_BACKEND` | adapter selection | `local`, `database` or `s3` (default `local`) |
| `LOCAL_STORAGE_PATH` | `local` backend | `storage/blobs` |
| `S3_ENDPOINT` | `s3` backend | `http://localhost:9000` |
| `S3_REGION` | `s3` backend | `us-east-1` |
| `S3_BUCKET` | `s3` backend | `simple-drive` |
| `S3_ACCESS_KEY` | `s3` backend | `minioadmin` |
| `S3_SECRET_KEY` | `s3` backend | `minioadmin-dummy-secret` |
| `DB_HOST`, `DB_PORT`, `DB_USERNAME`, `DB_PASSWORD` | PostgreSQL | `localhost`, `5432`, `postgres`, `postgres` |

The values in `.env.example` are local placeholders. `.env` is git-ignored.

## Running the application

```bash
bin/rails server
```

The API listens on `http://localhost:3000`.

## Storage backends

To switch backends, set `STORAGE_BACKEND` in `.env` and restart the server. No code changes are needed.

**Local file system**

```
STORAGE_BACKEND=local
LOCAL_STORAGE_PATH=storage/blobs
```

**Database**

```
STORAGE_BACKEND=database
```

No extra settings are needed. The payloads go into the `blob_payloads` table of the same database.

**S3-compatible (MinIO)**

```
STORAGE_BACKEND=s3
S3_ENDPOINT=http://localhost:9000
S3_REGION=us-east-1
S3_BUCKET=simple-drive
S3_ACCESS_KEY=minioadmin
S3_SECRET_KEY=minioadmin-dummy-secret
```

Start MinIO in a separate terminal. The credentials must match `S3_ACCESS_KEY` and `S3_SECRET_KEY`:

```bash
MINIO_ROOT_USER=minioadmin MINIO_ROOT_PASSWORD=minioadmin-dummy-secret minio server ~/minio-data --address :9000 --console-address :9001
```

Create the bucket. This uses the same signed HTTP client as the application:

```bash
bin/rails s3:create_bucket
```

The MinIO console is available at `http://localhost:9001`.

## Authentication

Every request must include the token from `API_TOKEN`:

```
Authorization: Bearer <API_TOKEN>
```

A missing or wrong token, or any other scheme such as `Basic`, gets `401 Unauthorized`. If `API_TOKEN` is not set, every request is rejected.

## API

### Store a blob

`POST /v1/blobs`

```bash
curl -X POST http://localhost:3000/v1/blobs \
  -H "Authorization: Bearer change-me-to-a-long-random-string" \
  -H "Content-Type: application/json" \
  -d '{"id":"hello","data":"SGVsbG8="}'
```

`201 Created`:

```json
{"id":"hello","size":"5","created_at":"2026-12-06T13:59:22Z"}
```

### Retrieve a blob

`GET /v1/blobs/<id>`

```bash
curl http://localhost:3000/v1/blobs/hello \
  -H "Authorization: Bearer change-me-to-a-long-random-string"
```

`200 OK`:

```json
{"id":"hello","data":"SGVsbG8=","size":"5","created_at":"2026-12-06T13:59:22Z"}
```

- `size` is the decoded size in bytes, returned as a string.
- `created_at` is UTC in ISO 8601 format.
- IDs may contain slashes and dots. For example, `/v1/blobs/photos/2026/cat.png` and `/v1/blobs/photos%2F2026%2Fcat.png` both refer to the ID `photos/2026/cat.png`.

### Errors

Errors are returned as `{"error": "<message>"}`.

| Status | When |
|---|---|
| `400 Bad Request` | Invalid JSON; missing, empty or non-string `id`; `data` that is not strict Base64 (RFC 4648, padding required, no whitespace) |
| `401 Unauthorized` | Missing or invalid Bearer token |
| `404 Not Found` | No blob with that ID |
| `409 Conflict` | A blob with that ID already exists |
| `502 Bad Gateway` | The storage backend failed or is unreachable |

## Tests

PostgreSQL must be running:

```bash
bin/rails test
```

To see each test and whether it ran or was skipped:

```bash
bin/rails test --verbose
```

- **API tests** (`test/integration/blobs_api_test.rb`): the same suite runs once per backend. It covers:
  - a save-and-retrieve round trip
  - a binary file
  - path-like and `../` IDs
  - invalid Base64 and invalid input
  - duplicate IDs
  - a missing blob
  - missing, wrong and non-Bearer tokens
- **Adapter tests** (`test/services/storage/`): text and binary round trips and missing keys for each adapter, plus checks specific to each backend.
- **Signature test**: `S3Signer` is checked against the example signature published in the AWS Signature V4 documentation.
- **S3 tests**: these make real HTTP requests to MinIO at `http://localhost:9000`. If MinIO is not running, they are skipped with the message `NEEDS LOCAL SERVICE: MinIO is not running`. Start MinIO as shown above to run them. They create the `simple-drive-test` bucket automatically.

## Limitations

- **S3:**
  - S3 compatibility was tested against MinIO only, not against AWS S3. The signing code is verified against AWS's published example.
  - Only path-style URLs and static access keys are supported. Temporary credentials (session tokens) are not.
- **Memory:** blobs are read and written entirely in memory, with no streaming. Very large files are not a target use case.
- **Switching backends:** existing blobs are not migrated. A blob is readable only while the backend that stored it is active.
- **Endpoints:** there are only create and read endpoints. There is no update, delete or list.
- **FTP:** the optional FTP backend is not implemented.
