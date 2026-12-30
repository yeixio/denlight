---
title: Moving the database
description: Move Lusoria's database from SQLite to PostgreSQL, from one PostgreSQL server to another, or back to a SQLite file, from Settings or the command line, with every row checked.
since: v0.2.7
sidebar:
  order: 13
---

Your accounts, watch history, ratings, collections and settings live in Lusoria's database: a SQLite file by default, or PostgreSQL. Lusoria can move all of it to another database for you, for example when your library outgrows SQLite, or when PostgreSQL should move to a NAS or another server.

It works in any direction:

- **SQLite to PostgreSQL**
- **PostgreSQL to another PostgreSQL**, such as from the Helm chart's bundled database to one on your NAS
- **PostgreSQL back to a SQLite file**

## How a move works

1. Lusoria makes its own tables in the new database, with the same schema and upgrades it uses itself, so the new database is exactly what this version of Lusoria expects.
2. It copies every table as it was at one moment.
3. It counts the rows of every table in both databases. If any table differs, nothing is switched over.
4. It switches over and opens on the new database.

The copy and its tables go in as one transaction, so a move that fails leaves nothing half done in the new database, and Lusoria carries on with the database it had.

**The old database keeps all its data.** Lusoria only adds a note to it saying where the database went, so a Lusoria whose settings still name the old database finds the new one. Keep the old database until you've [changed the settings](#after-the-move) and you're happy with the new one.

## Before you start

The new database must be **empty**:

- **PostgreSQL**: make an empty database owned by the user Lusoria signs in as. Lusoria makes the tables itself. With `psql`:

  ```sql
  CREATE USER lusoria WITH PASSWORD 'a long password';
  CREATE DATABASE lusoria OWNER lusoria;
  ```

  Its address looks like `postgres://lusoria:a%20long%20password@tower.local:5432/lusoria?sslmode=disable`. Characters such as spaces and `@` in the password are written as `%20` and `%40`. Any recent PostgreSQL works; the Helm chart bundles PostgreSQL 17.
- **SQLite**: the full path of a file that doesn't exist yet, on a disk that lasts. Lusoria makes it.

## In Settings

Admins move the database in **Settings → Server health → Database**, which says which database Lusoria uses now.

1. Pick **PostgreSQL** or **SQLite file** and type the new database's address or file.
2. Press **Check**. Lusoria connects to it and makes sure it isn't the database in use and has none of Lusoria's data yet. Nothing is copied or changed. If something's wrong, such as a wrong password or a database that doesn't exist yet, it says so.
3. Press **Move database**. Lusoria restarts, moves the database before anything else uses it (so nothing anyone does meanwhile is left behind), and opens on the new one. While it moves, the apps say the server is restarting and the web player shows how many rows are copied. Most libraries take seconds; a big one a minute or two.

![Settings → Server health → Database, with a PostgreSQL address checked and ready to move to](../images/database-move-check.webp)

If the server can't restart itself (the Windows server without the tray app, for example), the move waits for the next time you start Lusoria. **Cancel move** keeps everything as it is until then.

If the move doesn't work, Lusoria keeps using the database it had, unchanged, and Settings says why.

On Kubernetes, the data folder is emptied whenever Lusoria's pod is replaced, so Settings only offers PostgreSQL there.

## After the move

Settings then shows where the database came from and how many rows were copied. Until you change the server's settings to the new database, it also says that they still name the old one: Lusoria finds the new database through the note in the old one, so **the old one has to stay reachable until you change them**.

![After a move from SQLite to PostgreSQL: where it came from, and a reminder to change the server's settings](../images/database-moved.webp)

- **Docker or a package install**: set `LUSORIA_DATABASE_URL` to the new PostgreSQL address and restart Lusoria. For a move to SQLite, take `LUSORIA_DATABASE_URL` out; Lusoria uses `lusoria.db` in its [data folder](/docs/server/configuration/).
- **Kubernetes with the Helm chart**: see [below](#on-kubernetes).

Once Lusoria runs with its settings naming the new database, you can back up the old one and remove it. With SQLite, Lusoria [backs up](/docs/server/backups/) the new file by itself; with PostgreSQL, back it up with `pg_dump`.

## On Kubernetes

To move from the chart's bundled PostgreSQL to one somewhere else, such as a PostgreSQL container on your NAS:

1. Make an empty database there, as [above](#before-you-start), that the cluster can reach.
2. Move to it in **Settings → Server health → Database**. Lusoria's pod restarts in place and opens on the new database.
3. Change the chart's values to the new database, and turn the bundled one off:

   ```yaml
   postgresql:
     enabled: false
   database:
     # or existingSecret: a Secret with the address under "database-url"
     url: postgres://lusoria:password@tower.local:5432/lusoria?sslmode=disable
   ```

   With Argo CD, commit that and let it sync. Lusoria restarts on the new database directly.
4. The bundled database's volume is kept when the chart turns it off. Delete it once you're happy, such as with `kubectl delete pvc data-lusoria-postgresql-0` (the name follows your release).

## From the command line

`lusoria database` does the same with the server stopped, which suits a server you can't reach in a browser, or a script:

```sh
lusoria database where
lusoria database move --to 'postgres://lusoria:password@tower.local:5432/lusoria?sslmode=disable'
```

Stop the Lusoria server first: anything it writes during the move isn't copied. Give the same settings the server uses, such as `--data /data` or `LUSORIA_DATABASE_URL`, so the command finds the database it uses now. It prints each table's rows once they're checked:

```text
Moving /data/lusoria.db to postgres://lusoria:xxxxx@tower.local:5432/lusoria?sslmode=disable
          table   rows
    collections      3
        credits  48211
          items  31877
            ...
Copied 214562 rows in 41 tables in 8.4s; every table has the same number of rows in both.
```

`--copy-only` copies and checks without switching over, to try a move first. In Docker, run it in a stopped container's place with the same volumes and environment, such as `docker compose run --rm lusoria database move --to …`.

### Going back

`lusoria database undo-move` takes the note out of the old database, so Lusoria uses it again. Anything that changed in the new database since the move isn't in the old one; the new database is left as it is.
