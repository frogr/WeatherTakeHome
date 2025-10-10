# Weather Forecast App

Simple Rails app that pulls weather forecasts from the National Weather Service. Type in any US address and get current conditions plus a 7-day forecast.

## Quick Start

```bash
bundle install
bin/rails db:setup
bin/dev
```

Then open http://localhost:3000

Run tests with `bin/rails test`

## How it works

Pretty straightforward - geocode the address, hit the NWS API, cache the results. Three services handle the work:

- `AddressGeocoder` - OpenStreetMap Nominatim for free geocoding
- `WeatherApiClient` - Talks to NWS (requires a two-step API flow)
- `ForecastRetrievalService` - Ties it together, handles caching

**Why cache by zip code instead of full address?** NWS returns the same forecast for everything in a zip code, so caching by zip maximizes hits without losing accuracy. Cache lives for 30 minutes.

## Stack

Rails 8, PostgreSQL, Solid Cache, Tailwind. No API keys needed - both geocoding and weather APIs are free.

## Try it

Search for "Turlock, CA" or "95382" or "New York City"
