# SQL schema loads omit the data inserted by historical migrations.
# Keep existing source IDs, operator settings and provenance intact.
Imports::Source.insert_all([
  { key: "ourairports_airports", provider_key: "ourairports", dataset_key: "airports", target_kind: "airport",
    fetch_mode: "remote_dump", license_key: "ourairports", attribution_text: "OurAirports" },
  { key: "country_catalog", provider_key: "routeprint", dataset_key: "country_catalog", target_kind: "country",
    fetch_mode: "remote_dump", license_key: "multiple", attribution_text: "OurAirports (Public Domain); Unicode CLDR (Unicode License v3)" },
  { key: "wikidata_airlines", provider_key: "wikidata", dataset_key: "airlines", target_kind: "airline",
    fetch_mode: "api", license_key: "cc0", attribution_text: "Wikidata (CC0)" }
], unique_by: :key)
