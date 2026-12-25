#!/usr/bin/env bash
set -euo pipefail
: "${DB_HOST:?}" "${DB_NAME:?}" "${DB_USER:?}" "${DB_PASSWORD:?}" "${REDIS_SESSION_HOST:?}" "${REDIS_CACHE_HOST:?}" "${OPENSEARCH_HOST:?}"
bin/magento setup:config:set \
  --db-host="$DB_HOST" --db-name="$DB_NAME" --db-user="$DB_USER" --db-password="$DB_PASSWORD" \
  --session-save=redis --session-save-redis-host="$REDIS_SESSION_HOST" --session-save-redis-port=6379 --session-save-redis-db=0 \
  --cache-backend=redis --cache-backend-redis-server="$REDIS_CACHE_HOST" --cache-backend-redis-db=0 \
  --page-cache=redis --page-cache-redis-server="$REDIS_CACHE_HOST" --page-cache-redis-db=1 \
  --search-engine=opensearch --opensearch-host="$OPENSEARCH_HOST" --opensearch-port=443 --opensearch-enable-auth=0
bin/magento config:set system/full_page_cache/caching_application 2
bin/magento cache:flush
