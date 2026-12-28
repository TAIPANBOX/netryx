# The promise to whoever scrapes it

- **One series per device, never per destination.** (test: `TestPrometheusKeepsCardinalityPerDevice`)
- **A falling figure is never a counter.** Open connections are gauges;
  finished ones are counters. (test: `TestOpenConnectionVolumesAreGaugesNotCounters`)
