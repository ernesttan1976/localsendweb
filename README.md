# LocalSend Web App

A web app integrating WebRTC and WebSockets to share files with other LocalSend peers (browsers, or native versions).

Live: https://web.localsend.org

## Setup

Make sure to install [pnpm](https://pnpm.io).

```bash
npm install -g pnpm
```

Get dependencies

```bash
pnpm install
```

Start the development server

```bash
pnpm run dev
```

## Deployment

Generates the static website in the `dist` directory.

```bash
pnpm run generate
```

### Self-hosting

1. Clone this repo
2. Build: `docker build --tag localsend-web --file Containerfile`
3. Run: `docker run --rm --publish 8088:8088 --volume caddy-data:/data localsend-web`

## Contributing

### Adding a new language

1. Add new JSON file in `i18n/locales/` directory.
2. Add the new language in `nuxt.config.ts`.


### Running with Docker Compose (persistent, auto-restart)

Use Docker Compose to run the app with a persistent named volume and automatic restart.

Build and start the service in detached mode:

```powershell
docker compose up -d
```

If you need to rebuild the image after changes:

```powershell
docker compose up -d --build
```

To stop and remove the containers (the named volume remains):

```powershell
docker compose down
```

Note: Older systems use the `docker-compose` command (hyphen). Newer Docker CLI has `docker compose` as the recommended subcommand.


