# Contributing to Remap

Thank you for your interest in contributing to Remap! This document provides guidelines and information for contributors.

## Code of Conduct

By participating in this project, you agree to maintain a respectful and inclusive environment for everyone.

## How to Contribute

### Reporting Bugs

Before submitting a bug report:
1. Check existing [issues](https://github.com/abusamra/remap/issues) to avoid duplicates
2. Use the bug report template when creating a new issue
3. Include as much detail as possible:
   - Steps to reproduce
   - Expected vs actual behavior
   - Browser/OS information
   - Screenshots if applicable

### Suggesting Features

Feature requests are welcome! Please:
1. Check existing issues for similar suggestions
2. Use the feature request template
3. Explain the use case and why it would be valuable

### Pull Requests

1. **Fork and clone** the repository
2. **Create a branch** for your changes:
   ```bash
   git checkout -b feature/your-feature-name
   ```
3. **Set up the development environment**:
   ```bash
   bundle install
   python3 -m venv .venv
   .venv/bin/pip install s2cell
   bin/rails db:prepare
   ```
4. **Make your changes** following our coding standards
5. **Write tests** for new functionality
6. **Run the test suite**:
   ```bash
   bin/rails test
   bin/rubocop
   ```
7. **Commit your changes** with clear, descriptive messages
8. **Push and create a PR** against the `main` branch

## Development Setup

### Prerequisites

- Ruby 3.4+
- Python 3.x
- SQLite 3

### Running Locally

```bash
# Install dependencies
bundle install
python3 -m venv .venv
.venv/bin/pip install s2cell

# Set up credentials (you'll need your own API keys)
bin/rails credentials:edit

# Set up database
bin/rails db:prepare

# Start the server
bin/dev
```

### Running Tests

```bash
# All tests
bin/rails test

# Specific test file
bin/rails test test/services/s2_geometry_test.rb

# System tests
bin/rails test:system
```

### Code Style

We use RuboCop for Ruby code style. Run before committing:

```bash
bin/rubocop
bin/rubocop -a  # Auto-fix issues
```

## Project Structure

```
app/
├── controllers/     # Request handling
├── models/          # Data models (User, List, Place, Import)
├── services/        # Business logic (TakeoutImportService, S2Geometry)
├── views/           # ERB templates with Turbo Streams
└── javascript/      # Stimulus controllers

lib/tasks/           # Rake tasks (geocode:places, geocode:refine)
test/                # Test files
```

## Key Areas for Contribution

- **Geocoding accuracy** - Improving coordinate extraction from various URL formats
- **Import formats** - Supporting additional export formats beyond Google Takeout
- **UI/UX improvements** - Making the interface more intuitive
- **Performance** - Optimizing for large numbers of places
- **Documentation** - Improving guides and code documentation
- **Tests** - Increasing test coverage

## Questions?

Feel free to open an issue for any questions about contributing.
