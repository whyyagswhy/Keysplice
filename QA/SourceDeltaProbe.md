# When just part of the picture moves

The source view already reuses a picture when nothing changes. On the 96-step File Copy trace, every requested picture differs but 20,543 of 20,736 tile positions still match the previous request. The initial survey on `64f430c` measured 1,824 µs of CPU per request across three passes (median of the means). Decompressing just the unchanged tiles took 1,638 µs in a separate loop on the middle pair of frames. Copying a complete working raster into allocated memory took 67 µs. These are independent measurements. The operation timings overlap and cannot be added.

For a seek, the painter compares immutable tile objects against the source image it holds. It can skip over changes or go backwards. When every tile matches, the painter returns the same image. If at most half of the tiles differ, it copies the cached pixels into a new fixed-size buffer and uses the take compositor’s tile code to redraw only the changed rectangles. More changes use the original full decode. The cache advances only after all tiles and the new image succeed. The take has its own cache. There is no additional persistent raster.

## Reproduce

Run from the Keysplice root with Xcode, GNU `timeout` and the local baseline commit. The script builds both painters in one optimized Swift 6 process with IP access denied. Use the two bundled demos alone or add the generated stress clips with FFmpeg. The full noise fixture exceeds the payload limit. The command requests a 0.4-second excerpt without re-encoding. The resulting movie had 26 frames.

```sh
QA/measure-source-deltas.sh 64f430c

inputs=$(QA/Hunt/fixtures.sh)
timeout 25s ffmpeg -nostdin -v error -threads 1 -i "$inputs/noise.mp4" \
  -an -t 0.4 -c:v copy -movflags +faststart -n "$inputs/noise-short.mp4"
QA/measure-source-deltas.sh 64f430c Keysplice/Resources/{Delivery,Kinetic}.mp4 \
  "$inputs"/{dense,holds,sparse-square,ui4k,noise-short}.mp4
```

Each decoded clip drives both painters, with a fresh painter at the start of every timed pass. Forward and reverse passes visit every frame. Step alternates the two middle frames. Scrub jumps forward 23 frames modulo the clip length. Seek repeats a position ten times before advancing by one. Step, scrub and seek use the same 96 requests and starting positions as the window probe. The last image stays alive until its replacement arrives.

Each figure is the median of four mean times per request, alternating which implementation runs first. CPU time covers the calling thread. Elapsed time uses the uptime clock. Neither includes open, decode of the movie file, input delivery or window drawing. Frame assembly still includes unpacking compressed tiles. Ratios divide the before median by the after median. The machine was shared. Elapsed times include stalls from other jobs.

The paired File Copy sweep used 197 µs per frame instead of 2,387 µs (12.10×). On its two alternating frames, just two of 216 tiles usually change. That case showed the largest CPU ratio at 19.76×. Continuous random noise gave no useful savings. Compared with the baseline, its CPU times ranged from 3% slower to 1% faster depending on the sequence.

## Matched measurements

Apple M4, macOS 27.3, Xcode 27.3. Times in µs per source request. The Unchanged column counts the tile positions shared with the previous request, including any complete holds.

### Alternating frames

| Clip | Unchanged | CPU before → after | Ratio | Elapsed before → after | Ratio |
| --- | ---: | ---: | ---: | ---: | ---: |
| File Copy | 99.07% | 2,512.97 → 127.17 | 19.76× | 3,656.21 → 165.52 | 22.09× |
| Kinetic | 74.45% | 1,872.44 → 504.81 | 3.71× | 1,928.67 → 511.89 | 3.77× |
| Dense test pattern | 76.24% | 2,587.38 → 437.01 | 5.92× | 2,628.52 → 440.38 | 5.97× |
| Long holds | 100.00% | 2.99 → 1.10 | 2.72× | 3.32 → 1.11 | 2.99× |
| Square controls | 100.00% | 2.11 → 1.06 | 1.98× | 4.27 → 1.07 | 3.99× |
| 4K File Copy | 80.27% | 4,051.28 → 305.16 | 13.28× | 4,168.52 → 305.72 | 13.64× |
| Random noise | 0.00% | 2,939.22 → 3,001.32 | 0.98× | 3,009.18 → 3,224.11 | 0.93× |

### Scrubbing

| Clip | Unchanged | CPU before → after | Ratio | Elapsed before → after | Ratio |
| --- | ---: | ---: | ---: | ---: | ---: |
| File Copy | 77.67% | 2,553.46 → 398.07 | 6.41× | 3,905.72 → 516.66 | 7.56× |
| Kinetic | 30.39% | 1,825.39 → 1,464.53 | 1.25× | 1,847.73 → 1,478.51 | 1.25× |
| Dense test pattern | 48.69% | 2,572.63 → 1,354.64 | 1.90× | 2,654.63 → 1,365.83 | 1.94× |
| Long holds | 98.85% | 1,507.72 → 124.75 | 12.09× | 1,643.47 → 148.37 | 11.08× |
| Square controls | 99.29% | 1,911.55 → 121.28 | 15.76× | 5,610.99 → 181.08 | 30.99× |
| 4K File Copy | 78.42% | 3,924.67 → 413.82 | 9.48× | 3,943.46 → 415.22 | 9.50× |
| Random noise | 0.00% | 2,782.62 → 2,868.63 | 0.97× | 2,791.26 → 2,930.17 | 0.95× |

### Forward

| Clip | Unchanged | CPU before → after | Ratio | Elapsed before → after | Ratio |
| --- | ---: | ---: | ---: | ---: | ---: |
| File Copy | 92.45% | 2,386.50 → 197.20 | 12.10× | 2,701.44 → 229.04 | 11.79× |
| Kinetic | 71.43% | 2,415.15 → 889.40 | 2.72× | 3,724.28 → 1,167.98 | 3.19× |
| Dense test pattern | 74.58% | 2,627.50 → 580.35 | 4.53× | 2,686.86 → 588.49 | 4.57× |
| Long holds | 99.95% | 100.55 → 6.22 | 16.15× | 101.38 → 6.53 | 15.52× |
| Square controls | 99.98% | 104.82 → 7.59 | 13.80× | 126.47 → 8.58 | 14.74× |
| 4K File Copy | 80.38% | 4,145.22 → 389.04 | 10.65× | 4,261.81 → 389.88 | 10.93× |
| Random noise | 3.85% | 2,842.79 → 2,865.35 | 0.99× | 2,870.13 → 2,898.87 | 0.99× |

### Reverse

| Clip | Unchanged | CPU before → after | Ratio | Elapsed before → after | Ratio |
| --- | ---: | ---: | ---: | ---: | ---: |
| File Copy | 92.45% | 2,371.20 → 189.87 | 12.49× | 2,620.11 → 229.14 | 11.43× |
| Kinetic | 71.43% | 2,028.95 → 803.61 | 2.52× | 2,136.96 → 893.31 | 2.39× |
| Dense test pattern | 74.58% | 3,531.66 → 750.08 | 4.71× | 4,000.54 → 857.80 | 4.66× |
| Long holds | 99.95% | 99.10 → 5.76 | 17.20× | 99.72 → 5.80 | 17.19× |
| Square controls | 99.98% | 104.38 → 8.64 | 12.09× | 126.31 → 8.73 | 14.47× |
| 4K File Copy | 80.38% | 3,952.26 → 366.36 | 10.79× | 3,995.10 → 366.99 | 10.89× |
| Random noise | 3.85% | 2,747.03 → 2,729.28 | 1.01× | 2,752.49 → 2,736.96 | 1.01× |

### Repeating seeks

| Clip | Unchanged | CPU before → after | Ratio | Elapsed before → after | Ratio |
| --- | ---: | ---: | ---: | ---: | ---: |
| File Copy | 99.54% | 273.02 → 28.61 | 9.54× | 448.00 → 38.68 | 11.58× |
| Kinetic | 96.61% | 180.64 → 67.91 | 2.66× | 181.61 → 68.00 | 2.67× |
| Dense test pattern | 96.92% | 363.52 → 105.17 | 3.46× | 421.27 → 120.37 | 3.50× |
| Long holds | 99.94% | 36.00 → 4.17 | 8.63× | 36.60 → 5.41 | 6.77× |
| Square controls | 99.96% | 109.09 → 8.55 | 12.76× | 127.98 → 12.77 | 10.02× |
| 4K File Copy | 97.92% | 405.40 → 41.66 | 9.73× | 405.94 → 42.06 | 9.65× |
| Random noise | 89.58% | 310.81 → 309.58 | 1.00× | 313.57 → 311.20 | 1.01× |

## Retained images and validation

Every source request matched the direct full-frame decoder byte for byte (5,316 comparisons). The 5,714 additional checks include 5,351 source images and 328 interleaved take images compared with the previous painter. They also include 35 retained pictures compared with a fresh decode after arbitrary seeks. On the noise input 0 of 9,375 tile transitions kept the same object.

Live heap deltas in MiB relative to a fresh painter. Four earlier image references stay alive while 48 other frames are requested. After checking all four against direct decoding, the probe releases them and then rewinds to zero. This samples process allocations, including framework activity. It does not measure the process peak or graphics memory.

| Clip | Four references | After release | After rewind |
| --- | ---: | ---: | ---: |
| File Copy | 21.08 → 20.25 | 4.20 → 4.22 | -0.02 → 0.00 |
| Kinetic | 23.74 → 23.75 | 4.73 → 4.75 | -0.02 → 0.00 |
| Dense test pattern | 34.38 → 33.00 | 6.88 → 6.88 | 0.00 → 0.00 |
| Long holds | 20.63 → 19.25 | 6.88 → 6.88 | 0.00 → 0.00 |
| Square controls | 13.75 → 12.38 | 6.88 → 6.88 | 0.00 → 0.00 |
| 4K File Copy | 34.28 → 33.00 | 6.78 → 6.88 | -0.10 → 0.00 |
| Random noise | 34.38 → 34.38 | 6.87 → 6.88 | 0.00 → 0.00 |

The regression test changes pixels across a four-tile junction and on a partial edge. It checks that a damaged last tile cannot publish a partly updated picture, then seeks backwards and verifies the retained image contents. The Xcode suite passed all 48 tests without build warnings.
