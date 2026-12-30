## Country boundaries

Run `make country-boundaries` to rebuild `countries.geojson`. The generator
verifies the SHA-256 digests in `script/country_boundaries.rb` and compares
[OurAirports](https://raw.githubusercontent.com/davidmegginson/ourairports-data/main/countries.csv)
IDs and codes with the versioned membership CSV. Review any membership change
before regenerating. No geometry ships in the initial map bundle.

Natural Earth v5.1.2, [public domain](https://www.naturalearthdata.com/about/terms-of-use/)

- [1:50m map units](https://raw.githubusercontent.com/nvkelso/natural-earth-vector/v5.1.2/geojson/ne_50m_admin_0_map_units.geojson) supply the generalized layer. Aggregate by ISO_A2_EH, explicitly map Kosovo (KOS) to XK, and group Somaliland, northern Cyprus, Åland and Svalbard under SO, CY, FI and NO. Omit the disputed Siachen Glacier unit without an assigned code.
- [1:10m map units](https://raw.githubusercontent.com/nvkelso/natural-earth-vector/v5.1.2/geojson/ne_10m_admin_0_map_units.geojson) supply Gibraltar, the Paracel Islands and nine US Minor Outlying Islands absent at 1:50m.
- Only ZZ (OurAirports 302613, unassigned) has null geometry. Every other code has one MultiPolygon. Limit gzip size to 1 MiB.
