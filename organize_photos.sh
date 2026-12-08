#!/usr/bin/env bash

TARGET_DIR="${1:-.}"
cd "$TARGET_DIR" || exit 1

# Strip file:// prefix if Nemo passes a URI
TARGET_DIR="${TARGET_DIR#file://}"

shopt -s nullglob nocaseglob

# 1. Sort out if any new photos and videos in the current folder and moves them accordingly
for file in *.jpg *.jpeg *.png *.gif *.webp *.heic *.mp4 *.mov *.avi *.mkv; do
    [ -f "$file" ] || continue

    if [[ "$file" =~ ((19|20)[0-9]{2}) ]]; then
        year="${BASH_REMATCH[1]}"
        ext="${file##*.}"

        if [[ "${ext,,}" =~ ^(mp4|mov|avi|mkv)$ ]]; then
            target="$year/movies"
        else
            target="$year"
        fi

        mkdir -p "$target"
        mv -n -- "$file" "$target/"
    fi
done

# 2. If there are videos residing inside 4-digit year folders, moves them into Year/movies/
for year_dir in */; do
    year_dir="${year_dir%/}"
    [[ "$year_dir" =~ ^(19|20)[0-9]{2}$ ]] || continue

    for vid in "$year_dir"/*.mp4 "$year_dir"/*.mov "$year_dir"/*.avi "$year_dir"/*.mkv; do
        [ -f "$vid" ] || continue
        mkdir -p "$year_dir/movies"
        dest="$year_dir/movies/$(basename "$vid")"

        if [ ! -e "$dest" ]; then
            mv -- "$vid" "$dest"
        elif cmp -s -- "$vid" "$dest"; then
            # Identical file already exists in movies/; remove redundant copy in Year/
            rm -- "$vid"
        fi
    done
done

notify-send "Photo Organizer" "Finished sorting files in $(basename "$PWD")"
