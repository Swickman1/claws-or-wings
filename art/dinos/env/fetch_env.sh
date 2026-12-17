#!/bin/sh
# Downloads the CC0 Poly Haven sky + ground that render_trex.py uses (kept out of git, ~18 MB).
#   sh art/dinos/env/fetch_env.sh
cd "$(dirname "$0")" || exit 1
B=https://dl.polyhaven.org/file/ph-assets
curl -fsSLO "$B/HDRIs/hdr/2k/kloofendal_48d_partly_cloudy_puresky_2k.hdr"
for m in diff nor_gl rough; do
  curl -fsSLO "$B/Textures/jpg/2k/forest_ground_04/forest_ground_04_${m}_2k.jpg"
done
ls -la
