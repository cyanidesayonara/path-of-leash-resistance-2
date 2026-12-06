// Gràcia slice extract (tested 2026-12-06). Data (c) OpenStreetMap contributors, ODbL.
// Run: curl -s --data-urlencode data@tools/map/gracia.overpassql https://overpass-api.de/api/interpreter > gracia.osm.json
// Send it as a file: on Windows curl an inline regex with a non-ASCII letter silently matched nothing.
[out:json][timeout:120][bbox:41.3995,2.1545,41.4055,2.1605];
(
  way["building"];
  way["highway"~"^(footway|pedestrian|living_street|residential|service|tertiary|secondary)$"];
  way["place"="square"];
  node["natural"="tree"];
  node["amenity"~"^(bench|waste_basket|bicycle_parking|drinking_water|fountain)$"];
  node["highway"="street_lamp"];
  node["barrier"="bollard"];
  node["leisure"="outdoor_seating"];
);
out geom tags;
