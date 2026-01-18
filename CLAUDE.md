# Claude Code Project Guidelines

## Tech Stack

- Rails 8 with Hotwire (Turbo + Stimulus)
- Tailwind CSS v4
- SQLite

## Development Rules

### Dynamic UI Updates

Use Hotwire (Turbo Streams + Stimulus) as the default for dynamic page updates:

- **Turbo Streams** for server-pushed updates (progress bars, notifications, live data)
- **Turbo Frames** for partial page updates without full reload
- **Stimulus** for client-side interactivity that doesn't need server data

Avoid meta refresh tags or custom polling JavaScript when Turbo Streams can handle real-time updates via Action Cable.

### Secrets Management

Use Rails credentials (`bin/rails credentials:edit`) instead of environment variables for secrets:

- API keys, tokens, encryption keys go in credentials
- Access via `Rails.application.credentials.dig(:service, :key)`
- Development/test can use hardcoded fallbacks with `Rails.env.local?`
- Never commit secrets to version control
