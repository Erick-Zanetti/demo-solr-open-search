# Solr vs OpenSearch: Configuration Comparison Demo

A comprehensive, hands-on comparison of Apache Solr and OpenSearch configuration approaches, demonstrating the setup process, core search features, and key differences between the two platforms.

## Overview

This project provides a side-by-side comparison of **Apache Solr 8.11** and **OpenSearch 2.x** through a practical demonstration. Both search engines are configured with identical datasets (100,000 newspaper articles) to highlight configuration differences, setup complexity, and developer experience.

**Focus**: Configuration and setup experience, NOT performance benchmarking.

## Features

- **Fully Automated Setup**: Single `docker-compose up` command brings up both services with data indexed
- **Identical Dataset**: 100,000 semi-realistic newspaper articles for fair comparison
- **Core Search Features**: Text analysis, field mapping, basic authentication
- **Side-by-Side Queries**: Example queries in `.http` format for both platforms
- **Comprehensive Comparison**: Detailed analysis of configuration approaches

## Quick Start

### Prerequisites

- Docker and Docker Compose installed
- At least 8GB of available RAM
- 5GB of free disk space
- Optional: VS Code with REST Client extension for testing queries

### Running the Demo

1. Clone or download this repository
2. Navigate to the project directory:
   ```bash
   cd demo-solr-open-search
   ```

3. Start both services:
   ```bash
   docker-compose up
   ```

4. Wait for initialization (5-10 minutes):
   - Data generation: ~2 minutes
   - Solr indexing: ~2 minutes
   - OpenSearch indexing: ~2 minutes

5. Access the services:
   - **Solr**: http://localhost:8983/solr/
   - **OpenSearch**: http://localhost:9200/
     - No authentication required (security disabled for demo simplicity)

6. Test queries using `queries.http` (see [Query Examples](#query-examples))

### Stopping the Demo

```bash
docker-compose down
```

To remove all data and start fresh:
```bash
docker-compose down -v
```

## Architecture

### Service Overview

```
┌─────────────────────────────────────────────────────────┐
│                    Docker Compose                        │
├──────────────────┬──────────────────┬───────────────────┤
│   Data Generator │   Apache Solr    │   OpenSearch      │
│   (bash script)  │   Port: 8983     │   Port: 9200      │
│   100k articles  │   Collection:    │   Index:          │
│   → JSON file    │   "articles"     │   "articles"      │
└──────────────────┴──────────────────┴───────────────────┘
         ↓                  ↓                   ↓
    [Shared Volume: articles.json - 100,000 documents]
```

### Data Flow

1. **Generation**: Bash script creates 100,000 newspaper articles with semi-realistic content
2. **Storage**: Articles stored as JSON array in shared Docker volume
3. **Indexing**:
   - **Solr**: Init script posts JSON array to `/update/json/docs` endpoint
   - **OpenSearch**: Init script converts to NDJSON and uses `/_bulk` API
4. **Querying**: Both services ready for search queries via REST APIs

### Document Structure

Each article contains:
- `id` (integer): Unique identifier
- `title` (text): Article headline
- `body` (text): Article content (5-8 sentences)
- `author` (string): Author name
- `publish_date` (date): Publication timestamp (2020-2024)

## Configuration Walkthrough

### Apache Solr Configuration

**Location**: `solr/conf/`

#### managed-schema.xml
Defines the document structure and text analysis pipeline:

```xml
<!-- Field definition -->
<field name="title" type="text_en" indexed="true" stored="true"/>

<!-- Text analysis -->
<fieldType name="text_en" class="solr.TextField">
  <analyzer>
    <tokenizer class="solr.StandardTokenizerFactory"/>
    <filter class="solr.LowerCaseFilterFactory"/>
    <filter class="solr.StopFilterFactory" words="lang/stopwords_en.txt"/>
    <filter class="solr.PorterStemFilterFactory"/>
  </analyzer>
</fieldType>
```

**Key Features**:
- XML-based configuration
- Explicit field type definitions
- Separate index/query analyzer chains
- Copy fields for catch-all search

#### solrconfig.xml
Configures Solr's behavior and request handlers:

```xml
<!-- Request handler for search -->
<requestHandler name="/select" class="solr.SearchHandler">
  <lst name="defaults">
    <str name="df">_text_</str>
    <int name="rows">10</int>
  </lst>
</requestHandler>
```

**Key Features**:
- XML-based configuration
- Request handler definitions
- Cache configuration
- Update handler settings

### OpenSearch Configuration

**Location**: `opensearch/mappings/`

#### articles-mapping.json
Defines index structure and settings:

```json
{
  "mappings": {
    "properties": {
      "title": {
        "type": "text",
        "analyzer": "english"
      }
    }
  },
  "settings": {
    "analysis": {
      "analyzer": {
        "english_analyzer": {
          "type": "standard",
          "stopwords": "_english_"
        }
      }
    }
  }
}
```

**Key Features**:
- JSON-based configuration
- Mapping defines field types
- Settings configure analyzers
- Built-in analyzer references

## Query Examples

### Using queries.http

The `queries.http` file contains 5 example queries for each platform. To use:

1. **VS Code with REST Client extension**:
   - Open `queries.http`
   - Click "Send Request" above any query

2. **curl**:
   ```bash
   # Solr example
   curl "http://localhost:8983/solr/articles/select?q=title:Economic&rows=5"

   # OpenSearch example
   curl -u admin:Admin@123 -X POST http://localhost:9200/articles/_search \
     -H "Content-Type: application/json" \
     -d '{"query":{"match":{"title":"Economic"}},"size":5}'
   ```

3. **Browser**:
   - Solr queries can be accessed directly via GET URLs
   - OpenSearch requires a REST client for POST requests

### Query Syntax Comparison

| Operation | Solr | OpenSearch |
|-----------|------|------------|
| Simple search | `q=title:Economic` | `{"query":{"match":{"title":"Economic"}}}` |
| Field boosting | `title:Economic^2` | `{"title":{"query":"Economic","boost":2.0}}` |
| Date range | `fq=publish_date:[2023-01-01 TO 2023-12-31]` | `{"range":{"publish_date":{"gte":"2023-01-01","lte":"2023-12-31"}}}` |
| Multiple fields | `q=title:foo OR body:bar` | `{"multi_match":{"query":"foo bar","fields":["title","body"]}}` |

## Comprehensive Comparison Table

### Technical Foundation

| Dimension | Solr 8.11 | OpenSearch 2.x | Advantage |
|-----------|-----------|----------------|-----------|
| **Base Technology** | Apache Lucene 8.11 (native) | Apache Lucene via Elasticsearch fork | **Tie** - Same core technology |
| **Project Origin** | Apache Software Foundation (2004) | AWS fork of Elasticsearch (2021) | **Solr** - Longer history, more mature |
| **License** | Apache 2.0 | Apache 2.0 | **Tie** - Both fully open source |
| **Release Cycle** | Slower, stable releases | Faster, frequent updates | **OpenSearch** - More active development |
| **Query Language** | Lucene query syntax, URL parameters | JSON-based Query DSL | **Depends** - Solr simpler, OpenSearch more powerful |

### Configuration Approach

| Dimension | Solr 8.11 | OpenSearch 2.x | Advantage |
|-----------|-----------|----------------|-----------|
| **Config Format** | XML (schema, solrconfig) | JSON (mappings, settings) | **OpenSearch** - Modern, more intuitive |
| **Schema Definition** | `managed-schema.xml` with explicit field types | `mappings` with property definitions | **Solr** - More explicit, better documented |
| **Analyzer Setup** | XML tags with filter chains | JSON settings with analyzer references | **Tie** - Different styles, equal power |
| **Field Types** | Explicit fieldType definitions, highly customizable | Built-in types with inline customization | **Solr** - More flexible, reusable types |
| **Dynamic Fields** | Pattern-based with wildcard names | Dynamic templates with mapping patterns | **OpenSearch** - More powerful templates |
| **Configuration Complexity** | More verbose, but clear separation of concerns | More concise, but settings scattered | **Depends** - Preference-based |
| **Learning Curve** | Steeper initially, many XML files | Gentler start, JSON familiar to developers | **OpenSearch** - Easier entry point |
| **Documentation Quality** | Comprehensive, well-organized reference guide | Good, but scattered across docs | **Solr** - Better organized reference |

### API Design

| Dimension | Solr 8.11 | OpenSearch 2.x | Advantage |
|-----------|-----------|----------------|-----------|
| **Query API Style** | URL parameters (GET-friendly) | JSON DSL (POST-based) | **Solr** - Simpler for basic queries |
| **Query Complexity** | Limited by URL length, complex queries verbose | No URL limits, structured JSON | **OpenSearch** - Better for complex queries |
| **Response Format** | Configurable (JSON, XML, CSV, etc.) | JSON only | **Solr** - More flexible output |
| **Indexing API** | Multiple options (`/update`, `/update/json`) | Unified `_bulk` API with NDJSON | **OpenSearch** - More consistent |
| **API Consistency** | Multiple endpoints, some overlap | RESTful, predictable patterns | **OpenSearch** - Better REST design |
| **Bulk Operations** | Multiple approaches, less standardized | Strong bulk API with error handling | **OpenSearch** - Superior bulk indexing |

### Security & Authentication

| Dimension | Solr 8.11 | OpenSearch 2.x | Advantage |
|-----------|-----------|----------------|-----------|
| **Default Security** | No authentication by default | Security plugin enabled by default | **OpenSearch** - Secure by default |
| **Setup Complexity** | Requires manual security.json configuration | Basic auth ready out-of-box | **OpenSearch** - Easier to secure |
| **Authentication Methods** | Basic, Kerberos, PKI (via plugins) | Basic, SAML, LDAP, OIDC (built-in) | **OpenSearch** - More auth options |
| **Encryption** | TLS requires configuration | TLS/SSL built into security plugin | **OpenSearch** - Simpler encryption setup |
| **Fine-grained Access** | Rule-based, document-level security | Field-level and document-level security | **OpenSearch** - More granular control |

### Operational Aspects

| Dimension | Solr 8.11 | OpenSearch 2.x | Advantage |
|-----------|-----------|----------------|-----------|
| **Docker Setup** | Official image, straightforward | Official image, requires security config | **Solr** - Simpler Docker setup |
| **Memory Requirements** | 2-4GB minimum for production | 4-8GB minimum for production | **Solr** - Lower resource requirements |
| **Startup Time** | Fast (10-20 seconds) | Moderate (20-40 seconds) | **Solr** - Faster startup |
| **Admin UI** | Excellent built-in UI | Basic Dashboards, needs separate setup | **Solr** - Superior built-in UI |
| **Monitoring** | JMX, metrics, good plugin ecosystem | Built-in performance analyzer | **OpenSearch** - Better default monitoring |
| **Clustering** | SolrCloud with Zookeeper | Built-in cluster coordination | **OpenSearch** - Simpler clustering |
| **Backup/Restore** | Collection API, snapshot support | Snapshot/restore API, S3 integration | **Tie** - Both have good backup tools |

### Developer Experience

| Dimension | Solr 8.11 | OpenSearch 2.x | Advantage |
|-----------|-----------|----------------|-----------|
| **Initial Setup Time** | 15-30 minutes (moderate complexity) | 10-20 minutes (straightforward) | **OpenSearch** - Faster setup |
| **Configuration Clarity** | Clear separation, but many files | Unified in mappings/settings | **OpenSearch** - Less file management |
| **Error Messages** | Detailed XML validation errors | Clear JSON parsing errors | **Tie** - Both have good error reporting |
| **Query Testing** | Simple GET URLs in browser | Requires REST client or curl | **Solr** - Easier ad-hoc testing |
| **Schema Updates** | Requires core reload | Dynamic mapping, no restart needed | **OpenSearch** - More flexible |
| **Community Size** | Large, mature community | Growing rapidly | **Solr** - More community resources |
| **Stack Overflow** | 25k+ questions, mature answers | 5k+ questions, growing | **Solr** - More Q&A available |
| **Cloud Ecosystem** | Supported by major cloud providers | Native AWS support, growing elsewhere | **OpenSearch** - Better AWS integration |

### Feature Availability

| Dimension | Solr 8.11 | OpenSearch 2.x | Advantage |
|-----------|-----------|----------------|-----------|
| **Faceting** | Rich faceting features | Good faceting, called "aggregations" | **Solr** - More mature faceting |
| **Highlighting** | Multiple highlighters, very flexible | Good highlighting, less customization | **Solr** - More highlighting options |
| **Suggestions** | Spell checking, autocomplete | Term suggestions, completion | **Tie** - Different implementations |
| **Geospatial** | Excellent geo support | Good geo queries | **Solr** - More geo features |
| **Machine Learning** | External integration needed | ML Commons plugin available | **OpenSearch** - Built-in ML features |
| **Vector Search** | Plugin required | Native k-NN support | **OpenSearch** - Better vector search |
| **SQL Support** | Parallel SQL with plugin | SQL plugin included | **OpenSearch** - Built-in SQL |

## Key Findings

### Configuration Experience

1. **Solr's XML vs OpenSearch's JSON**:
   - **Solr**: More verbose, but explicit and well-documented. Separation between schema and config is clear.
   - **OpenSearch**: More concise, modern JSON format familiar to web developers. Single mapping file is easier to manage.

2. **Learning Curve**:
   - **Solr**: Steeper initial learning curve due to multiple XML files and concepts (fieldTypes, copyFields, requestHandlers).
   - **OpenSearch**: Gentler entry point, especially for developers familiar with JSON APIs and RESTful services.

3. **Query Complexity**:
   - **Solr**: Simple queries are very easy (URL parameters), but complex queries become unwieldy.
   - **OpenSearch**: Consistent JSON DSL is more powerful for complex queries, but requires REST client for testing.

4. **Security Setup**:
   - **Solr**: Security is opt-in, requires manual configuration. Good for development, risky for production.
   - **OpenSearch**: Security is mandatory out-of-box. More secure by default, but requires credentials immediately.

5. **Documentation**:
   - **Solr**: Comprehensive, well-organized reference guide. Clear examples for most features.
   - **OpenSearch**: Good documentation, but sometimes assumes Elasticsearch knowledge. Growing rapidly.

### When to Choose Solr

- **Rich text search** is primary use case
- **Faceting and highlighting** are critical features
- Team prefers **explicit configuration** over conventions
- **Mature, stable** platform is required
- Lower **resource requirements** are important
- **Geospatial search** is a key requirement
- Integration with **Apache ecosystem** is needed

### When to Choose OpenSearch

- **Modern JSON APIs** are preferred
- **Vector search** or **ML features** are needed
- **Built-in security** is a requirement
- Team has **Elasticsearch experience**
- **AWS ecosystem** integration is important
- **Fast iteration** and frequent updates are valued
- **Kubernetes/cloud-native** deployment is planned

## Conclusion

Both Apache Solr and OpenSearch are powerful, production-ready search platforms built on Apache Lucene. The choice between them depends more on **team preferences**, **existing infrastructure**, and **specific feature requirements** than on fundamental technical superiority.

### Configuration Perspective Summary

- **Solr** offers a more **traditional, explicit configuration approach** with excellent documentation and a mature ecosystem. It's ideal for teams that value stability, comprehensive features, and clear separation of concerns.

- **OpenSearch** provides a **modern, developer-friendly experience** with built-in security, growing ML capabilities, and strong cloud-native support. It's ideal for teams seeking rapid development, AWS integration, and familiar JSON-based APIs.

For this demo with 100,000 newspaper articles and core search features:
- **Solr** was slightly more verbose to configure but offered clearer separation of concerns
- **OpenSearch** was faster to set up initially and felt more familiar to web developers
- Both performed their core function—full-text search—equally well once configured

The "better" choice depends entirely on your team's priorities and existing expertise.

## Project Structure

```
demo-solr-open-search/
├── docker-compose.yml          # Orchestrates both services
├── README.md                   # This file
├── implementation-spec.md      # Detailed implementation specification
├── queries.http                # Example queries for both platforms
├── init/
│   ├── generate-data.sh        # Generates 100k newspaper articles
│   ├── setup-solr.sh          # Solr initialization and indexing
│   └── setup-opensearch.sh    # OpenSearch initialization and indexing
├── solr/
│   └── conf/
│       ├── solrconfig.xml     # Solr configuration
│       └── managed-schema.xml # Solr schema definition
└── opensearch/
    └── mappings/
        └── articles-mapping.json  # OpenSearch index mapping
```

## Troubleshooting

### Services won't start

```bash
# Check Docker resources
docker stats

# View logs
docker-compose logs solr
docker-compose logs opensearch
```

### Data not indexed

```bash
# Check init container logs
docker-compose logs solr-init
docker-compose logs opensearch-init

# Verify data file was created
docker-compose exec solr ls -lh /data/
```

### Out of memory errors

```bash
# Increase Docker memory limit to 8GB+
# Reduce heap sizes in docker-compose.yml
```

### OpenSearch connection errors

```bash
# Security is disabled for demo simplicity
# No credentials required
# Check docker-compose.yml for configuration
```

## Additional Resources

### Apache Solr
- Official Documentation: https://solr.apache.org/guide/8_11/
- Solr Reference Guide: https://solr.apache.org/guide/
- Community: https://solr.apache.org/community.html

### OpenSearch
- Official Documentation: https://opensearch.org/docs/latest/
- OpenSearch GitHub: https://github.com/opensearch-project
- Community Forums: https://forum.opensearch.org/

### Comparison Articles
- BigData Boutique: Solr vs OpenSearch comparison
- Apache Lucene: https://lucene.apache.org/

## License

This demonstration project is provided as-is for educational purposes. Both Apache Solr and OpenSearch are licensed under Apache 2.0.

---

**Project Version**: 1.0
**Last Updated**: 2026-02-04
**Solr Version**: 8.11
**OpenSearch Version**: 2.x (latest)
