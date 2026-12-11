# Black Knight Puzzle

Black Knight Puzzle is a daily chess puzzle application built with Elixir,
Phoenix, and LiveView.

**[Play Black Knight Puzzle](https://blackknightpuzzle.com/)**

## How to play

- Move the black knight onto the daily puzzle's displayed goal square.
- Click a piece to select it, then click its destination square to move it.
- Track your moves using the displayed move count.
- Sign in before solving to save your daily score. Sign in to save future
  daily scores if you have already solved today's puzzle.

## Prerequisites

- Elixir and Erlang/OTP: `mix.exs` specifies Elixir `~> 1.14`.
  CI uses Elixir **1.15.7** and OTP **25.3.2.6**.
- PostgreSQL must be running before setup or database-backed tests. CI uses
  PostgreSQL 16.
- Node.js is needed for the existing theme JavaScript tests; CI runs them with
  **Node 24**.

The local development database settings in `config/dev.exs` are:

| Setting | Default |
| --- | --- |
| Host | `localhost` |
| Username | `postgres` |
| Password | `postgres` |
| Database | `black_knight_puzzle_dev` |

These are local development settings; adjust `config/dev.exs` if your local
PostgreSQL credentials differ.

## Run locally

From the repository root, with PostgreSQL running:

```sh
mix setup
mix phx.server
```

`mix setup` fetches dependencies, creates and migrates the database, runs seeds,
and installs and builds the assets.

Open [http://localhost:4000](http://localhost:4000) in your browser.

## Testing

From the repository root, after fetching dependencies and starting PostgreSQL:

```sh
mix test
```

The `mix test` alias creates and migrates the test database before running tests,
so the configured test database user must have permission to create it.

Run the existing theme JavaScript tests with the same command used by CI (Node 24):

```sh
node --experimental-vm-modules --test assets/js/theme.test.cjs
```
