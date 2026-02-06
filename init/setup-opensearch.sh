#!/bin/sh

#
# OpenSearch Setup and Indexing Script
# Creates index with mapping and indexes articles
#

set -e

OPENSEARCH_HOST="demo-opensearch"
OPENSEARCH_PORT="9200"
INDEX="articles"
DATA_FILE="/data/articles.json"
MAPPING_FILE="/mappings/articles-mapping.json"
BULK_FILE="/tmp/bulk-data.ndjson"
# No authentication needed - security disabled

echo "========================================="
echo "OpenSearch Setup and Indexing"
echo "========================================="
echo "OpenSearch Host: $OPENSEARCH_HOST:$OPENSEARCH_PORT"
echo "Index: $INDEX"
echo "Data File: $DATA_FILE"
echo "Mapping File: $MAPPING_FILE"
echo "========================================="
echo ""

# Function to wait for OpenSearch to be ready
wait_for_opensearch() {
  echo "Waiting for OpenSearch to be ready..."
  local retries=30
  local count=0

  while [ $count -lt $retries ]; do
    if curl -sf "http://$OPENSEARCH_HOST:$OPENSEARCH_PORT/" > /dev/null 2>&1; then
      echo "OpenSearch is ready!"
      return 0
    fi
    count=$((count + 1))
    echo "Waiting for OpenSearch... ($count/$retries)"
    sleep 5
  done

  echo "ERROR: OpenSearch did not become ready in time"
  exit 1
}

# Function to create index with mapping
create_index() {
  echo ""
  echo "Creating index '$INDEX' with mapping..."

  # Check if mapping file exists
  if [ ! -f "$MAPPING_FILE" ]; then
    echo "ERROR: Mapping file not found: $MAPPING_FILE"
    exit 1
  fi

  # Delete index if it exists
  curl -sf -X DELETE \
    "http://$OPENSEARCH_HOST:$OPENSEARCH_PORT/$INDEX" > /dev/null 2>&1 || true

  # Create index with mapping
  local response=$(curl -sf \
    -X PUT \
    -H "Content-Type: application/json" \
    --data-binary @"$MAPPING_FILE" \
    "http://$OPENSEARCH_HOST:$OPENSEARCH_PORT/$INDEX" 2>&1)

  if [ $? -eq 0 ]; then
    echo "Index '$INDEX' created successfully!"
  else
    echo "ERROR: Failed to create index"
    echo "Response: $response"
    exit 1
  fi
}

# Function to convert JSON array to NDJSON for bulk indexing
convert_to_ndjson() {
  echo ""
  echo "Converting data to NDJSON format for bulk indexing..."

  if [ ! -f "$DATA_FILE" ]; then
    echo "ERROR: Data file not found: $DATA_FILE"
    exit 1
  fi

  # Convert JSON array to NDJSON format
  # Each document needs an index action line followed by the document
  # Using sed and awk for conversion (available in curlimages/curl)
  echo "Processing 100,000 documents..."

  # Remove [ and ] from array, split on }, and create NDJSON
  sed '1d;$d' "$DATA_FILE" | \
  awk '
    BEGIN { RS="},"; ORS=""; doc="" }
    {
      # Remove leading whitespace and comma
      gsub(/^[[:space:]]*,?[[:space:]]*/, "")
      # Add back the closing brace if not present
      if ($0 !~ /}$/) { $0 = $0 "}" }
      # Print index action
      print "{\"index\":{\"_index\":\"articles\"}}\n"
      # Print document
      print $0 "\n"
    }
  ' > "$BULK_FILE"

  local size=$(du -h "$BULK_FILE" | cut -f1)
  echo "NDJSON bulk file created: $BULK_FILE (Size: $size)"
}

# Function to index articles using Bulk API
index_articles() {
  echo ""
  echo "Starting bulk indexing..."
  echo "This may take a few minutes for 100,000 documents..."

  if [ ! -f "$BULK_FILE" ]; then
    echo "ERROR: Bulk data file not found: $BULK_FILE"
    exit 1
  fi

  # Bulk index the articles
  local response=$(curl -sf \
    -X POST \
    -H "Content-Type: application/x-ndjson" \
    --data-binary @"$BULK_FILE" \
    "http://$OPENSEARCH_HOST:$OPENSEARCH_PORT/_bulk" 2>&1)

  if [ $? -eq 0 ]; then
    # Check for errors in bulk response
    local errors=$(echo "$response" | grep -o '"errors":[^,]*' | grep -o 'true\|false')
    if [ "$errors" = "false" ]; then
      echo "Articles indexed successfully!"
    else
      echo "WARNING: Some documents may have failed to index"
      echo "Check OpenSearch logs for details"
    fi
  else
    echo "ERROR: Failed to index articles"
    echo "Response: $response"
    exit 1
  fi
}

# Function to refresh index
refresh_index() {
  echo ""
  echo "Refreshing index..."

  curl -sf -X POST \
    "http://$OPENSEARCH_HOST:$OPENSEARCH_PORT/$INDEX/_refresh" > /dev/null

  echo "Index refreshed"
}

# Function to verify document count
verify_count() {
  echo ""
  echo "Verifying document count..."

  local response=$(curl -sf \
    "http://$OPENSEARCH_HOST:$OPENSEARCH_PORT/$INDEX/_count")

  if [ $? -eq 0 ]; then
    # Extract count from response
    local count=$(echo "$response" | grep -o '"count":[0-9]*' | grep -o '[0-9]*')
    echo "Total documents in OpenSearch: $count"

    if [ "$count" -ge 100000 ]; then
      echo "SUCCESS: All documents indexed correctly!"
    else
      echo "WARNING: Expected 100,000 documents but found $count"
    fi
  else
    echo "ERROR: Failed to verify document count"
    exit 1
  fi
}

# Function to cleanup
cleanup() {
  echo ""
  echo "Cleaning up temporary files..."
  rm -f "$BULK_FILE"
  echo "Cleanup complete"
}

# Main execution
echo "Step 1: Waiting for OpenSearch..."
wait_for_opensearch

echo ""
echo "Step 2: Creating index with mapping..."
create_index

echo ""
echo "Step 3: Converting data to NDJSON..."
convert_to_ndjson

echo ""
echo "Step 4: Bulk indexing articles..."
index_articles

echo ""
echo "Step 5: Refreshing index..."
refresh_index

echo ""
echo "Step 6: Verifying document count..."
verify_count

echo ""
echo "Step 7: Cleanup..."
cleanup

echo ""
echo "========================================="
echo "OpenSearch setup complete!"
echo "Index URL: http://localhost:$OPENSEARCH_PORT/$INDEX"
echo "========================================="
