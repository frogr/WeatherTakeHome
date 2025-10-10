# Weather Forecast App

A simple Rails app that shows weather forecasts for any US address using the National Weather Service API.

## What it does

Enter an address (or just a city/zip code) and get:
- Current temperature
- Today's high and low
- 7-day extended forecast
- Cached results (30 minutes) for faster repeat lookups

## Setup

```bash
# Install dependencies
bundle install

# Setup database
bin/rails db:setup

# Run the app
bin/dev
```

Visit http://localhost:3000

## Running tests

```bash
bin/rails test
```

## How it works

The app uses three main services:

1. **AddressGeocoder** - Converts addresses to lat/lng coordinates (uses OpenStreetMap)
2. **WeatherApiClient** - Fetches forecast data from the National Weather Service
3. **ForecastRetrievalService** - Orchestrates everything and handles caching

Forecasts are cached by zip code (not full address) since NWS returns identical forecasts for all addresses in the same zip.

## Tech stack

- Rails 8
- PostgreSQL
- Solid Cache (database-backed caching)
- Tailwind CSS
- No API keys required (all free APIs)

## Try these searches

- Turlock, CA
- 95382
- San Francisco, California
- New York City
