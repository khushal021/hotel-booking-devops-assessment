# Hotel Booking - DevOps Assessment

Terraform infrastructure design + local database reliability (backup, restore,
seed data, query optimization) for a hotel booking platform.

**Architecture:** `Internet -> ALB -> ECS/Fargate -> RDS (private)`

Actual AWS deployment is not required for this assessment. Terraform is
validated locally via `fmt`, `init`, `validate`, and `plan`. Database tasks
run fully locally via Docker Compose.

---

## Repository Structure

```
infra/
  modules/
    network/   # VPC, public/private subnets, IGW, NAT, security groups
    ecs/       # ALB, target group, ECS cluster, Fargate task + service, IAM
    rds/       # RDS instance (private), Secrets Manager credential storage
  envs/
    dev/       # small instance, 1-day backup retention, deletion protection OFF
    prod/      # larger instance, 30-day retention, deletion protection ON, Multi-AZ
db/
  migrations/  # schema (hotel_bookings, booking_events) + indexes
  seed/        # 150 rows of seed data across multiple orgs/cities/statuses
scripts/
  backup.sh    # timestamped pg_dump
  restore.sh   # restores into a fresh DB and verifies row counts
docker-compose.yml
.github/workflows/terraform-plan.yml   # fmt/init/validate/plan on PRs
```

---

## Part 1-2: Terraform Infrastructure

### Design
- **network module**: VPC with 2 public subnets (ALB) and 2 private subnets
  (ECS + RDS) across 2 AZs, an Internet Gateway, a single NAT Gateway, and
  three security groups chained so that only the ALB is internet-facing:
  `ALB SG (0.0.0.0/0) -> ECS SG (from ALB SG only) -> RDS SG (from ECS SG only)`.
  RDS has `publicly_accessible = false` and lives only in private subnets.
- **rds module**: RDS Postgres instance, `db_subnet_group` restricted to
  private subnets, storage encrypted, and credentials auto-generated
  (`random_password`) and stored in AWS Secrets Manager rather than in any
  `.tf`/`.tfvars` file.
- **ecs module**: Public ALB + target group + listener, ECS cluster,
  Fargate task definition (reads DB credentials from Secrets Manager via
  the `secrets` block) and service running in private subnets with
  `assign_public_ip = false`.

### Environments (dev vs prod)

| Setting | dev | prod |
|---|---|---|
| DB instance class | `db.t4g.micro` | `db.r6g.large` |
| Backup retention | 1 day | 30 days |
| Deletion protection | `false` | `true` |
| Multi-AZ | `false` | `true` |
| ECS desired count | 1 | 2 |
| Terraform state | `dev/terraform.tfstate` (separate S3 key/bucket) | `prod/terraform.tfstate` (separate S3 key/bucket) |

Each environment is a fully separate root module (`infra/envs/dev`,
`infra/envs/prod`) with its own backend block, variables, and `.tfvars`, so
`dev` and `prod` never share state.

### Validating Terraform locally

```bash
cd infra/envs/dev      # or infra/envs/prod

terraform fmt -check -recursive ../../
terraform init -backend=false     # no AWS backend/creds needed just to validate
terraform validate
terraform plan -refresh=false
```

> Before running against real AWS, update the `backend "s3"` block in
> `main.tf` with your own bucket/DynamoDB table, remove `-backend=false`,
> and configure AWS credentials.

### Part 3: CI - Terraform Plan on PRs (optional, implemented)

`.github/workflows/terraform-plan.yml` runs on every PR touching `infra/**`,
for both `dev` and `prod`:
1. `terraform fmt -check -recursive`
2. `terraform init -backend=false` (no real AWS credentials needed in CI)
3. `terraform validate`
4. `terraform plan -refresh=false`

The plan output is both **uploaded as a workflow artifact** and **posted as
a PR comment** via `actions/github-script`.

---

## Part 4-5: Local Database, Seed Data, and Indexing

### Run it

```bash
docker compose up -d
```

This starts Postgres 16 and automatically (via
`scripts/init-run-order.sh`, wired into `docker-entrypoint-initdb.d`):
1. runs `db/migrations/001_create_tables.sql` (schema)
2. runs `db/migrations/002_indexes.sql` (indexes)
3. loads `db/seed/seed_data.sql` (150 seed rows)

This only runs on the **first** container start (fresh volume). To re-seed
from scratch:

```bash
docker compose down -v
docker compose up -d
```

### Seed data

`seed_data.sql` generates:
- 150 `hotel_bookings` rows spread across 4 orgs, 5 cities
  (delhi, mumbai, pune, bangalore, hyderabad), and 4 statuses
  (confirmed, cancelled, completed, pending)
- `created_at` timestamps spread over the last 90 days, so the "last 30
  days" filter in the target query has a realistic mix of matching and
  non-matching rows
- `booking_events` for ~60% of bookings (1-3 events each)

### Query optimization

Target query:

```sql
SELECT org_id, status, COUNT(*), SUM(amount)
FROM hotel_bookings
WHERE city = 'delhi'
  AND created_at >= NOW() - INTERVAL '30 days'
GROUP BY org_id, status;
```

**Index added** (`db/migrations/002_indexes.sql`):

```sql
CREATE INDEX idx_hotel_bookings_city_created_at
    ON hotel_bookings (city, created_at DESC)
    INCLUDE (org_id, status, amount);
```

**Why this shape:**
- `city` is an equality filter, so it's the **leading column** - Postgres
  can jump straight to the matching rows instead of scanning the table.
- `created_at` is a range filter (`>= NOW() - INTERVAL '30 days'`), so it's
  the **second column** - combined with the equality column, this lets
  Postgres do a single contiguous index range scan for "delhi AND last 30
  days" instead of filtering after a broader scan.
- `org_id`, `status`, and `amount` are added via `INCLUDE` rather than as
  extra key columns. They're only needed for the `SELECT`/`GROUP BY`, not
  for filtering, so putting them in `INCLUDE` gives an **index-only scan**
  (Postgres never has to touch the heap/table at all to answer this
  query) while keeping the index smaller/cheaper to maintain than if they
  were full key columns.
- A second, smaller index on `booking_events(booking_id)` is included to
  support any join/lookup from a booking to its events.

To verify the plan is actually using the index:

```bash
docker exec -it hotel-booking-db psql -U app_admin -d hotel_bookings_db -c "
EXPLAIN ANALYZE
SELECT org_id, status, COUNT(*), SUM(amount)
FROM hotel_bookings
WHERE city = 'delhi'
  AND created_at >= NOW() - INTERVAL '30 days'
GROUP BY org_id, status;"
```

You should see `Index Only Scan using idx_hotel_bookings_city_created_at`
in the plan.

---

## Part 6: Backup and Restore

```bash
# Create a timestamped backup of the running local DB
./scripts/backup.sh
# -> writes backups/hotel_bookings_db_<timestamp>.dump

# Restore the most recent backup into a FRESH database
# (hotel_bookings_db_restore), so the original data is never touched
./scripts/restore.sh
```

### How restore is verified

`restore.sh` restores into a separate database
(`hotel_bookings_db_restore`) rather than overwriting the original, then
runs a row-count check against both databases and prints them side by
side:

```
Original DB (hotel_bookings_db):
 hotel_bookings | booking_events
----------------+----------------
            150 |             ~135

Restored DB (hotel_bookings_db_restore):
 hotel_bookings | booking_events
----------------+----------------
            150 |             ~135
```

If the two counts match, the restore is verified as successful. You can
also manually spot-check specific rows:

```bash
docker exec -it hotel-booking-db psql -U app_admin -d hotel_bookings_db_restore \
  -c "SELECT * FROM hotel_bookings LIMIT 5;"
```

To restore a specific (older) backup instead of the latest one:

```bash
./scripts/restore.sh backups/hotel_bookings_db_20260101_120000.dump
```

---

## Full Local Verification Walkthrough

```bash
# 1. Database
docker compose up -d
./scripts/backup.sh
./scripts/restore.sh

# 2. Terraform (run per environment)
cd infra/envs/dev
terraform fmt -check -recursive ../../
terraform init -backend=false
terraform validate
terraform plan -refresh=false

cd ../prod
terraform fmt -check -recursive ../../
terraform init -backend=false
terraform validate
terraform plan -refresh=false
```
