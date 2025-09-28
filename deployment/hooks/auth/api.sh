#!/bin/bash
# api.sh - API testing tool for Flow backend services

# Configuration
BASE='http://localhost:8000'
NODE='550e8400-e29b-41d4-a716-446655440000'
GRAPH_ID='graph-123'
CONNECTION_ID='conn-456'
TOKEN='test-token'

# Common curl function
api_call() {
    local method="$1"
    local endpoint="$2"
    local description="$3"
    
    echo "================ $description ================"
    curl -X "$method" "$endpoint" \
        -H "Content-Type: application/json" \
        -H "Authorization: Bearer $TOKEN" \
        -s | jq .
    echo ""
}


# Node CRUD operations
nodes() {
    api_call "GET" "${BASE}/nodes" "Nodes API"
}

node() {
    api_call "GET" "${BASE}/nodes/${NODE}" "Single Node API"
}

create_node() {
    api_call "POST" "${BASE}/nodes" "Create Node API"
}

update_node() {
    api_call "PUT" "${BASE}/nodes/${NODE}" "Update Node API"
}

delete_node() {
    api_call "DELETE" "${BASE}/nodes/${NODE}" "Delete Node API"
}

# Directory variations
directories() {
    api_call "GET" "${BASE}/directories" "Directories API"
}

# Removed - this endpoint doesn't exist in API Gateway

directories_tree() {
    api_call "GET" "${BASE}/directories/tree" "Directories Tree API"
}

directories_contents() {
    api_call "GET" "${BASE}/directories/contents" "Directories Contents API"
}

directories_search() {
    api_call "GET" "${BASE}/directories/search" "Directories Search API"
}

# Graph-node operations
graph_nodes() {
    api_call "GET" "${BASE}/graph-nodes/${GRAPH_ID}" "Graph Nodes API"
}

graph_nodes_create() {
    api_call "POST" "${BASE}/graph-nodes/${GRAPH_ID}" "Create Graph Node API"
}

graph_nodes_item() {
    api_call "GET" "${BASE}/graph-nodes/${GRAPH_ID}/${NODE}" "Graph Node Item API"
}

graph_nodes_update() {
    api_call "PUT" "${BASE}/graph-nodes/${GRAPH_ID}/${NODE}" "Update Graph Node API"
}

graph_nodes_delete() {
    api_call "DELETE" "${BASE}/graph-nodes/${GRAPH_ID}/${NODE}" "Delete Graph Node API"
}

# Graph connections operations
graph_connections() {
    api_call "GET" "${BASE}/graph-connections/${GRAPH_ID}" "Graph Connections API"
}

graph_connections_create() {
    api_call "POST" "${BASE}/graph-connections/${GRAPH_ID}" "Create Graph Connection API"
}

graph_connections_item() {
    api_call "GET" "${BASE}/graph-connections/${GRAPH_ID}/${CONNECTION_ID}" "Graph Connection Item API"
}

graph_connections_update() {
    api_call "PUT" "${BASE}/graph-connections/${GRAPH_ID}/${CONNECTION_ID}" "Update Graph Connection API"
}

graph_connections_delete() {
    api_call "DELETE" "${BASE}/graph-connections/${GRAPH_ID}/${CONNECTION_ID}" "Delete Graph Connection API"
}

# Removed - this endpoint doesn't exist in API Gateway

# Complete node information
complete() {
    api_call "GET" "${BASE}/nodes/${NODE}/complete" "Complete Node API"
}

# Search nodes
search_nodes() {
    local query="${1:-}"
    local endpoint="${BASE}/nodes/search"
    if [ -n "$query" ]; then
        endpoint="${endpoint}?q=${query}"
    fi
    api_call "GET" "$endpoint" "Search Nodes API"
}

# Help function to show all available commands
show_help() {
    echo "Available API commands:"
    echo ""
    echo "Node Operations:"
    echo "  nodes             - GET /nodes"
    echo "  node              - GET /nodes/{id}"
    echo "  create_node       - POST /nodes"
    echo "  update_node       - PUT /nodes/{id}"
    echo "  delete_node       - DELETE /nodes/{id}"
    echo "  complete          - GET /nodes/{id}/complete"
    echo "  search_nodes      - GET /nodes/search"
    echo ""
    echo "Directory Operations:"
    echo "  directories       - GET /directories"
    echo "  directories_tree  - GET /directories/tree"
    echo "  directories_contents - GET /directories/contents"
    echo "  directories_search - GET /directories/search"
    echo ""
    echo "Graph Node Operations:"
    echo "  graph_nodes       - GET /graph-nodes/{graphId}"
    echo "  graph_nodes_create - POST /graph-nodes/{graphId}"
    echo "  graph_nodes_item  - GET /graph-nodes/{graphId}/{nodeId}"
    echo "  graph_nodes_update - PUT /graph-nodes/{graphId}/{nodeId}"
    echo "  graph_nodes_delete - DELETE /graph-nodes/{graphId}/{nodeId}"
    echo ""
    echo "Graph Connection Operations:"
    echo "  graph_connections - GET /graph-connections/{graphId}"
    echo "  graph_connections_create - POST /graph-connections/{graphId}"
    echo "  graph_connections_item - GET /graph-connections/{graphId}/{connectionId}"
    echo "  graph_connections_update - PUT /graph-connections/{graphId}/{connectionId}"
    echo "  graph_connections_delete - DELETE /graph-connections/{graphId}/{connectionId}"
    echo ""
    echo "Usage: ./api.sh <command>"
    echo "Example: ./api.sh nodes"
}

# If script is called with arguments, execute the function
if [ $# -gt 0 ]; then
    "$@"
else
    show_help
fi