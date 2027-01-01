# The optimized build, measured (2.5.5)

cyrius 6.8.8 can make an optimized build of a program for x86_64 Linux, Intel
macOS and agnos: `cyrius build --release`. This page has all 46 rows of
`tests/bcyr/yukti.bcyr` in three builds: 2.5.4 on its pin (cyrius 6.8.6),
2.5.5 (cyrius 6.8.8) as a plain build, and 2.5.5 as an optimized one.
`src/` is the same code in all three.

Over the 46 rows (geometric mean) 2.5.5 takes 32 % fewer instructions than
2.5.4, and 57 % fewer as an optimized build. The times fall by 24 % and 40 %.

- No row takes more instructions. The best plain row saves 38 %, the least 18 %;
  optimized they save between 45 % and 65 %.
- Most rows below 5 ns (`is_attach`, `is_removable`, `display_name_label`, ...)
  take as long as before: that time is mostly the call from the bench loop.
- `query_permissions` is one `stat` of `/dev/null` and `query_health_miss` two
  opens that fail, so most of their time is the kernel's and moves little.

The CLI, `yukti`, on a machine with six block devices: 2.74 million
instructions for one listing, 1.76 million and 1.02 million optimized. Its
size: 109,280 bytes, 88,800, and 64,224 optimized.

## How it was measured

- **Instructions:** user instructions of one call, from `perf stat`: a program
  that calls the row's function 2,000 and 22,000 times, the difference divided
  by 20,000. They hold the call from the loop. Each was counted twice, with the
  same result.
- **Rows with a \*** look names up in a map, and a map hashes with a seed that
  every process draws anew, so one process says little: `extract_caps_usb` of
  2.5.4 took between 3,158 and 6,591. These are the mean of two times 201
  processes, rounded to ten. The two halves differ by less than 1.5 %.
- **Times:** the median of 22 runs of the bench program, in nanoseconds. The
  three builds ran in turns, pinned to one Zen 5 core, on a machine that did
  other work too. Two series of 11 differ by up to 14 %, most rows by less than
  8 %, so read a small difference in time as none.

`history.csv` and `results.md` have no row for 2.5.5: they hold the times of a
plain build alone.

## The rows

Instructions · nanoseconds of one call.

| | 2.5.4, cyrius 6.8.6 | 2.5.5 | 2.5.5, optimized |
|---|---:|---:|---:|
| device_id/create | 781 · 32 | 516 · 22 | 352 · 18.1 |
| device_id/eq | 1,804 · 73 | 1,183 · 54 | 773 · 40 |
| device_info/create | 1,436 · 62 | 907 · 46 | 616 · 39 |
| device_info/display_name_label | 62 · 3.1 | 50 · 3.2 | 34 · 3.3 |
| device_info/display_name_fallback | 1,401 · 66 | 900 · 54 | 607 · 41 |
| device_info/size_display_zero | 2,053 · 89 | 1,304 · 72 | 864 · 56 |
| device_info/size_display_gb | 1,644 · 73 | 1,089 · 52 | 711 · 38 |
| device_info/has_cap_hit | 81 · 4.5 | 60 · 3.5 | 37 · 3.3 |
| device_info/has_cap_miss | 81 · 4.4 | 60 · 3.5 | 37 · 3.3 |
| device_info/is_removable | 62 · 3.1 | 50 · 3.3 | 34 · 3.3 |
| device_info/is_mounted | 74 · 4.2 | 58 · 4.3 | 39 · 4.1 |
| capabilities/contains_check | 54 · 2.3 | 40 · 2.4 | 28 · 2.4 |
| capabilities/bitwise_or_all | 33 · 1.5 | 27 · 1.5 | 18 · 1.5 |
| device_event/create | 1,379 · 118 | 929 · 106 | 631 · 92 |
| device_event/is_attach | 59 · 3.1 | 46 · 3.2 | 31 · 3.1 |
| device_event/is_removable | 62 · 3.1 | 50 · 3.2 | 32 · 3.0 |
| event_collector/push_100 | 12,680 · 848 | 8,809 · 603 | 6,613 · 548 |
| storage/filesystem_parse | 508 · 14.7 | 330 · 10.1 | 207 · 8.0 |
| storage/filesystem_parse_case | 494 · 14.9 | 325 · 10.6 | 201 · 7.8 |
| storage/filesystem_parse_unknown | 6,275 · 202 | 3,886 · 111 | 2,677 · 74 |
| storage/validate_mount_ok | 5,090 · 172 | 3,140 · 93 | 2,013 · 64 |
| storage/validate_mount_forbidden | 3,830 · 160 | 2,442 · 112 | 1,565 · 73 |
| storage/validate_mount_deep | 6,499 · 224 | 4,056 · 130 | 2,471 · 86 |
| storage/default_mount_point | 2,152 · 104 | 1,461 · 79 | 925 · 55 |
| storage/mount_options_create | 516 · 21 | 341 · 16.4 | 236 · 14.1 |
| storage/find_mount_in | 8,326 · 328 | 5,532 · 250 | 3,095 · 196 |
| storage/find_mount_in_miss | 11,636 · 396 | 7,726 · 287 | 4,192 · 254 |
| storage/unescape_mount_path | 2,948 · 146 | 1,998 · 108 | 1,208 · 75 |
| optical/detect_disc_type_cd | 411 · 14.4 | 271 · 9.3 | 180 · 7.1 |
| optical/detect_disc_type_dvd | 1,351 · 49 | 860 · 29 | 566 · 21 |
| optical/detect_disc_type_bluray | 4,852 · 178 | 3,012 · 93 | 2,083 · 66 |
| optical/detect_disc_type_unknown | 7,874 · 285 | 4,876 · 146 | 3,354 · 104 |
| optical/toc_audio_count | 279 · 12.1 | 203 · 11.6 | 133 · 10.3 |
| optical/toc_audio_duration | 315 · 13.9 | 233 · 13.1 | 143 · 11.5 |
| device_queries/query_permissions | 235 · 174 | 161 · 170 | 102 · 161 |
| device_queries/query_health_miss | 5,803 · 1,038 | 3,729 · 953 | 2,324 · 870 |
| udev/classify_usb \* | 3,930 · 160 | 2,680 · 121 | 1,510 · 73 |
| udev/classify_optical \* | 2,300 · 108 | 1,600 · 74 | 920 · 49 |
| udev/classify_dm | 6,425 · 268 | 4,372 · 192 | 2,460 · 124 |
| udev/extract_caps_usb \* | 3,740 · 132 | 2,640 · 104 | 1,350 · 63 |
| udev/extract_caps_optical \* | 4,890 · 190 | 3,410 · 122 | 1,710 · 82 |
| udev/classify_and_extract \* | 7,760 · 308 | 5,390 · 236 | 2,890 · 142 |
| udev/device_info_from_udev \* | 18,630 · 804 | 12,810 · 588 | 6,940 · 368 |
| udev/device_info_from_udev_opt \* | 16,540 · 729 | 11,480 · 511 | 6,160 · 327 |
| udev/parse_uevent | 6,090 · 259 | 3,780 · 190 | 2,147 · 141 |
| serialization/device_info_json | 14,521 · 638 | 9,828 · 442 | 5,650 · 314 |
