# Tdarr on homelab

Tdarr runs on `homelab` with the Intel Arc A770 (`gpu.intel.com/i915`) and the
Jellyfin FFmpeg 8.1 build in the node image. The live configuration is stored in
Tdarr's SQLite database, not in this repository; this file records the intended
state.

## Libraries

| Library | Path | Processing |
|---|---|---|
| disk1-movies | `/media/home-media/disk1/movies` | disabled until disk1 has free space |
| disk1-tv | `/media/home-media/disk1/tv` | disabled until disk1 has free space |
| disk2-movies | `/media/home-media/disk2/movies` | enabled |
| disk2-tv | `/media/home-media/disk2/tv` | enabled |
| disk3-movies | `/media/home-media/disk3/movies` | enabled |
| disk3-tv | `/media/home-media/disk3/tv` | enabled |

No other media directories are Tdarr libraries. Web-video, YouTube, music,
books, podcasts, and photo directories are excluded.

## Global settings

- Scratch directory: `/temp`, mounted from `/media/data-ssd/tdarr-temp` on NVMe.
- Output: in place (`.`).
- Schedule: 01:00-06:00 daily.
- One transcode GPU worker, one health-check worker (health checks disabled per library for now).
- `autoAcceptTranscodes`: true.
- `stagedFileLimit`: 1 so a replacement is copied back before the next job starts.
- `runMkvpropedit`: false; the source disks are slow and disk1 is nearly full.
- Process priority: below normal.
- Scanner threads: 1 per library.

## Plugin stack

Each library runs:

1. `Tdarr_Plugin_bsh1_Boosh_FFMPEG_QSV_HEVC`
2. `Tdarr_Plugin_a9he_New_file_size_check`

QSV HEVC inputs:

| Input | Value |
|---|---|
| container | mkv |
| encoder | hevc_qsv |
| enable_10bit | true |
| target_bitrate_modifier | 0.55 |
| encoder_speedpreset | slow |
| bitrate_cutoff | 3000 kbps |
| min_average_bitrate | 1800 kbps |
| max_average_bitrate | 0 |
| reconvert_hevc | false |
| force_conform | false |
| extra_qsv_options | empty |

The plugin skips HEVC, AV1, and VP9, and aborts on Dolby Vision or HDR10+.
Sources below 3 Mbps are left untouched.

## Validation

A 1080p H.264 movie was encoded to HEVC 10-bit (`yuv420p10le`) at 432-570 fps.
The replacement retained DTS 5.1 audio and duration, and shrank from 8.0 GB to
4.9 GB. A second title shrank from 2.18 GB to 1.32 GB. A 2.25 Mbps source was
marked `Not required`, and a Dolby Vision/HDR10+ source aborted as intended.
