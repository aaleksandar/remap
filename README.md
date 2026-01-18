# Remap

**Share your Google Maps saved places with the world.**

Remap lets you import your saved places from Google Takeout and display them on a beautiful, shareable map. Perfect for sharing travel recommendations, favorite spots, or curated lists with friends.

[Live Demo](https://remap.live) | [Report Bug](https://github.com/abusamra/remap/issues) | [Request Feature](https://github.com/abusamra/remap/issues)

## Features

- **Google Takeout Import** - Import saved places from Google Maps export files (JSON and CSV)
- **Beautiful Maps** - Display places on interactive Mapbox maps with custom icons
- **Public Profiles** - Share your places with a simple URL like `remap.live/username`
- **Multiple Lists** - Organize places into lists (Saved Places, Want to Go, Favorites, etc.)
- **Privacy Controls** - Toggle lists between public and private
- **Real-time Updates** - Live progress during imports via Turbo Streams
- **Free Geocoding** - Extracts coordinates from Google's S2 cell IDs without API costs

## Tech Stack

- **Ruby on Rails 8** with SQLite
- **Hotwire** (Turbo + Stimulus) for real-time UI
- **Tailwind CSS** for styling
- **Mapbox GL JS** for maps
- **Solid Queue** for background jobs
- **Google OAuth** for authentication
- **Python + s2cell** for coordinate decoding

## Getting Started

### Prerequisites

- Ruby 3.4+
- Python 3 with `s2cell` package
- Node.js (for asset compilation)

### Installation

1. **Clone the repository**
   ```bash
   git clone https://github.com/abusamra/remap.git
   cd remap
   ```

2. **Install dependencies**
   ```bash
   bundle install

   # Set up Python environment for S2 geometry decoding
   python3 -m venv .venv
   .venv/bin/pip install s2cell
   ```

3. **Set up credentials**
   ```bash
   bin/rails credentials:edit
   ```

   Add the following:
   ```yaml
   google:
     client_id: your_google_oauth_client_id
     client_secret: your_google_oauth_client_secret

   mapbox:
     access_token: your_mapbox_public_token
   ```

4. **Set up the database**
   ```bash
   bin/rails db:prepare
   ```

5. **Start the development server**
   ```bash
   bin/dev
   ```

   Visit `http://localhost:3000`

### Getting API Keys

#### Google OAuth
1. Go to [Google Cloud Console](https://console.cloud.google.com/)
2. Create a new project or select existing
3. Enable the "Google+ API" (for OAuth)
4. Go to Credentials > Create Credentials > OAuth Client ID
5. Set authorized redirect URI to `http://localhost:3000/auth/google_oauth2/callback`

#### Mapbox
1. Sign up at [Mapbox](https://www.mapbox.com/)
2. Copy your default public token from the account page

## Usage

### Importing Places from Google Takeout

1. Go to [Google Takeout](https://takeout.google.com/)
2. Select only "Saved" (for lists) and/or "Maps (your places)" (for starred places)
3. Download and extract the archive
4. In Remap, go to Import and upload the files:
   - `Saved Places.json` - Your starred places (most accurate coordinates)
   - `Favorite places.csv`, `Want to go.csv`, etc. - Your custom lists

**Note:** JSON files contain exact coordinates. CSV files use S2 cell IDs which may have slight location inaccuracies (~100-500m).

### Sharing Your Places

Your public profile is available at `remap.live/your-username`. You can:
- Toggle individual lists between public/private
- Share direct links to specific lists
- Copy your profile URL from the dashboard

## Development

### Running Tests
```bash
bin/rails test        # Unit and integration tests
bin/rails test:system # System tests with browser
```

### Code Style
```bash
bin/rubocop           # Ruby linting
```

### Background Jobs
```bash
bin/jobs              # Start Solid Queue worker
```

## Deployment

The app is configured for deployment with [Kamal](https://kamal-deploy.org/) or any Docker-based platform.

```bash
docker build -t remap .
docker run -d -p 80:80 -e RAILS_MASTER_KEY=<key> remap
```

See `config/deploy.yml` for Kamal configuration.

## Contributing

Contributions are welcome! Please see [CONTRIBUTING.md](CONTRIBUTING.md) for guidelines.

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Acknowledgments

- [Mapbox](https://www.mapbox.com/) for beautiful maps
- [s2cell](https://pypi.org/project/s2cell/) Python library for S2 geometry decoding
- [OpenStreetMap](https://www.openstreetmap.org/) for geocoding fallback
