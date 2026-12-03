# bike gps

turn-by-turn navigation for the garmin forerunner 55, which doesn't do it on its own.

![the watch screens](images/screens.png)

you build a route, upload the gpx on a small website, and the watch shows an arrow, the distance to the next turn and the street name. it uses the watch's own gps, so the phone can stay in your pocket (it's only needed to sync routes). it also records the activity to a normal .fit file.

## making routes

i draw them on [gpx.studio](https://gpx.studio), export the gpx and upload it on [bike.marmota.dev.br](https://bike.marmota.dev.br), the hosted site that sends routes to the watch. any gpx with a track works, as long as it follows the roads you want to ride.

![the site](images/site.png)

## how it works

- the site turns the gpx into a tiny binary route (a few hundred bytes) and finds the turns
- street names for each turn come from openrouteservice
- you get 10 slots. on the watch, open the app and hit refresh
- the first time, "site code" on the watch gives you a 6 character code to type on the site
- pick a route, wait for gps, hit start. up shows time and distance, down shows the map

## features

- arrows with distance, plus the street name when there is one
- start anywhere: far from the route it picks up from the nearest point
- map with the route, rotated to your heading, and a line back when you are off it
- 10 route slots
- records a .fit activity, with the sport you choose
- activity profiles: cycling, running, walking, hiking (turn warnings and the minimum speed for heading change per profile)
- english and portuguese (br), switchable on the watch and on the site
- built for low memory and battery: no allocations while drawing, gps only while a route is open

only cycling has been tried outside. the other profiles use guessed numbers.

## setup

you need the connect iq sdk and a developer key, plus a cloudflare account for the site and api.

```
npm install
./scripts/check.sh      # lint, types, tests, build of the watch app, the site and the worker
npm run deploy          # site and worker
```

the watch app ends up in `watch/out/app.prg`. copy it to `GARMIN/APPS/` on the watch.

## stack

- watch: monkey c, connect iq 9
- site: vite, typescript
- api: cloudflare worker and kv
- maps: openrouteservice for street names

## license

mit
