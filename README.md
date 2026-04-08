# Tutr

## Heroku deployment

This app is configured for Heroku with:

- Puma for the `web` dyno
- Solid Queue for the `worker` dyno
- PostgreSQL as the primary app and job database
- Redis for Action Cable / Turbo Streams broadcast pubsub in production

### Required addons

- Heroku Postgres
- Heroku Redis

### Required config vars

- `RAILS_MASTER_KEY`
- `DATABASE_URL`
- `REDIS_URL`

### Proc types

- `web`: runs Puma
- `worker`: runs `bin/jobs start`
- `release`: runs `db:prepare`

### Recommended dynos

- 1 `web`
- 1 `worker`

### Notes

- Solid Queue is configured to use the primary PostgreSQL database on Heroku.
- Turbo Streams broadcasts in production rely on Redis-backed Action Cable, so `REDIS_URL` must be present.
- `db:prepare` is run during the Heroku release phase to keep both app and Solid Queue tables ready.
