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
