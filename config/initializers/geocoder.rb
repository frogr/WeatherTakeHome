Geocoder.configure(
  lookup: :nominatim,
  timeout: 5,
  language: :en,
  use_https: true,
  http_headers: { "User-Agent" => "WeatherTakeHomeApp/1.0" },
  cache: Rails.cache,
  cache_prefix: "geocoder:",
  units: :mi
)
