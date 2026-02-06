#!/bin/sh

#
# Solr Setup and Indexing Script
# Waits for Solr to be ready, verifies collection, and indexes articles
#

set -e

SOLR_HOST="demo-solr"
SOLR_PORT="8983"
COLLECTION="articles"
DATA_FILE="/data/articles.json"

echo "========================================="
echo "Solr Setup and Indexing"
echo "========================================="
echo "Solr Host: $SOLR_HOST:$SOLR_PORT"
echo "Collection: $COLLECTION"
echo "Data File: $DATA_FILE"
echo "========================================="
echo ""

# Function to wait for Solr to be ready
wait_for_solr() {
  echo "Waiting for Solr to be ready..."
  local retries=30
  local count=0

  while [ $count -lt $retries ]; do
    if curl -sf "http://$SOLR_HOST:$SOLR_PORT/solr/" > /dev/null 2>&1; then
      echo "Solr is ready!"
      return 0
    fi
    count=$((count + 1))
    echo "Waiting for Solr... ($count/$retries)"
    sleep 5
  done

  echo "ERROR: Solr did not become ready in time"
  exit 1
}

# Function to check if collection exists
check_collection() {
  echo "Checking if collection '$COLLECTION' exists..."
  local retries=10
  local count=0

  while [ $count -lt $retries ]; do
    if curl -sf "http://$SOLR_HOST:$SOLR_PORT/solr/$COLLECTION/admin/ping" > /dev/null 2>&1; then
      echo "Collection '$COLLECTION' is ready!"
      return 0
    fi
    count=$((count + 1))
    echo "Waiting for collection... ($count/$retries)"
    sleep 3
  done

  echo "ERROR: Collection '$COLLECTION' is not available"
  exit 1
}

# Function to index articles
index_articles() {
  echo ""
  echo "Starting to index articles..."
  echo "This may take a few minutes for 100,000 documents..."

  # Check if data file exists
  if [ ! -f "$DATA_FILE" ]; then
    echo "ERROR: Data file not found: $DATA_FILE"
    exit 1
  fi

  # Index the articles using Solr's JSON update endpoint
  # The articles.json file contains a JSON array of documents
  local response=$(curl -sf \
    -X POST \
    -H "Content-Type: application/json" \
    --data-binary @"$DATA_FILE" \
    "http://$SOLR_HOST:$SOLR_PORT/solr/$COLLECTION/update/json/docs?commit=true" 2>&1)

  if [ $? -eq 0 ]; then
    echo "Articles indexed successfully!"
  else
    echo "ERROR: Failed to index articles"
    echo "Response: $response"
    exit 1
  fi
}

# Function to verify document count
verify_count() {
  echo ""
  echo "Verifying document count..."

  local response=$(curl -sf \
    "http://$SOLR_HOST:$SOLR_PORT/solr/$COLLECTION/select?q=*:*&rows=0&wt=json")

  if [ $? -eq 0 ]; then
    # Extract numFound from response (basic parsing)
    local count=$(echo "$response" | grep -o '"numFound":[0-9]*' | grep -o '[0-9]*')
    echo "Total documents in Solr: $count"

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

# Main execution
echo "Step 1: Waiting for Solr..."
wait_for_solr

echo ""
echo "Step 2: Checking collection..."
check_collection

echo ""
echo "Step 3: Indexing articles..."
index_articles

echo ""
echo "Step 4: Verifying document count..."
verify_count

echo ""
echo "========================================="
echo "Solr setup complete!"
echo "Collection URL: http://localhost:$SOLR_PORT/solr/$COLLECTION"
echo "========================================="
