# ZoneClearer telemetry API

ZoneClearerAPI version stays 1. New calls are optional. Older clients can ignore them.

All calls are read-only and safe to call with pcall. If ZoneClearer is not ready, they return empty results instead of failing.

## Existing route reads

- `GetVersion()` returns `1`.
- `GetChangeCounter()` returns a number that rises when the route or trail changes.
- `RegisterCallback("RouteChanged", fn)` calls `fn` when that happens.
- `GetNextStops(max)` returns the next stops.
- `GetTrail(maxPoints)` returns the current trail.
- `GetQuestAreas(max)` returns compact objective areas.
- `GetRouteSnapshot()` returns the current route snapshot. The result is reused until the route changes.
- `ActiveGuardFlag()` returns the active guard flag, or nothing.

## Debug sharing

Setting: `ZoneClearerDB.debugLogging`. Default `true`.

### `GetDebugLogging()`

Returns `true` or `false`.

### `GetDebugErrors(sinceId)`

`sinceId` is optional. When given, only entries whose `seq` is greater than `sinceId` are returned. Pass nothing to read the whole buffer.

Returns:

```
{
  enabled = true or false,
  nextId = number,
  nextSeq = number,
  version = "1.20.4",
  entries = {
    {
      id = number,          -- stable for a repeated error
      seq = number,         -- rises on every record, including repeats
      message = string,
      stack = string,       -- first stack lines
      count = number,
      firstTime = number,   -- GetTime()
      lastTime = number,
      version = string,
    },
  },
}
```

The buffer keeps the last 20 distinct ZoneClearer errors. A repeat of the same message raises `count` and `lastTime` and keeps the same `id`.

Only errors whose message or stack mentions ZoneClearer are kept. Other addons' errors are left to the previous error handler.

When `debugLogging` is off, `enabled` is false and `entries` is empty.

### `GetPerfSummary()`

Returns:

```
{
  enabled = true or false,
  windowSeconds = 60,
  version = "1.20.4",
  subsystems = {
    arrow = { totalMs = number, calls = number, worstMs = number, over8 = number, over16 = number },
    pathfinder = { ... },
    routing = { ... },
    scan = { ... },
    pins = { ... },
    trail = { ... },
    snapshot = { ... },
    refresh = { ... },
    periodic = { ... },
  },
  refreshReasons = { QUEST_LOG_UPDATE = number, PARTY_SYNC = number },
  refreshSkips = { QUEST_LOG_UPDATE = number },
}
```

Times cover the last 60 seconds. `over8` and `over16` count calls that took more than 8 ms and more than 16 ms.

`refreshReasons` counts full refreshes that ran, grouped by the event that asked for them. `refreshSkips` counts requests that were ignored because quest, objective, and party state had not changed.

When `debugLogging` is off, `enabled` is false and `subsystems` is empty.

`/zc perf` prints the same summary in chat, including the refresh reasons.

### `GetRefreshReasons()`

Returns:

```
{
  enabled = true or false,
  version = "1.20.6",
  reasons = { QUEST_LOG_UPDATE = number, PARTY_SYNC = number },
  skips = { BAG_UPDATE_DELAYED = number },
}
```

When `debugLogging` is off, `enabled` is false and both tables are empty.
