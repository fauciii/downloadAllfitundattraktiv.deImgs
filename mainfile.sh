#!/bin/bash

# ============================================
# Image Downloader for fitundattraktiv.de
# ============================================

OUTPUT_DIR=~/Downloads/fitundattraktiv
mkdir -p "$OUTPUT_DIR"

echo "Starting download to $OUTPUT_DIR"
echo "================================================"

# Step 1: Collect all blog post URLs from all 125 pages (right now there are 125 pages with each page having 10 blog posts)
echo "Collecting blog post URLs from 125 pages"

POST_URLS_FILE=$(mktemp)

for page in $(seq 1 125); do #change the number 125, if more pages get added
  if [ $page -eq 1 ]; then
    PAGE_URL="https://www.fitundattraktiv.de/"
  else
    PAGE_URL="https://www.fitundattraktiv.de/page/$page/"
  fi

  echo "  Scanning page $page/125: $PAGE_URL" #change number 125, if more pages get added

  curl -s "$PAGE_URL" \
    | grep -oE 'https://www\.fitundattraktiv\.de/[a-z0-9_-]+/' \
    | grep -v 'wp-content\|wp-includes\|page\|category\|tag' \
    | sort -u \
    >> "$POST_URLS_FILE"
done

# Deduplicate post URLs
UNIQUE_POSTS=$(sort -u "$POST_URLS_FILE")
TOTAL_POSTS=$(echo "$UNIQUE_POSTS" | wc -l | tr -d ' ')
echo ""
echo "Found $TOTAL_POSTS unique blog posts"
echo "================================================"

# Step 2: Visit each post and download images
echo "Downloading images from each post..."
echo ""

COUNTER=0
while IFS= read -r post_url; do
  COUNTER=$((COUNTER + 1))
  echo "[$COUNTER/$TOTAL_POSTS] $post_url"

  # Extract all wp-content/uploads image URLs from this post
  curl -s "$post_url" \
    | grep -oE 'https://www\.fitundattraktiv\.de/wp-content/uploads/[0-9]{4}/[0-9]{2}/[^"'\'' >]+\.(jpg|jpeg|png|gif|webp|PNG|JPG|GIF)' \
    | sort -u \
    | while read img_url; do
        FILENAME=$(basename "$img_url")
        DEST="$OUTPUT_DIR/$FILENAME"

        # Skip if already downloaded
        if [ -f "$DEST" ]; then
          echo "Skipping (exists): $FILENAME"
        else
          echo "Downloading: $FILENAME"
          curl -s -o "$DEST" "$img_url"
        fi
      done

done <<< "$UNIQUE_POSTS"

rm "$POST_URLS_FILE"

echo ""
echo "================================================"
echo "All done! Images saved to: $OUTPUT_DIR"
echo "Total images: $(ls $OUTPUT_DIR | wc -l | tr -d ' ')"
