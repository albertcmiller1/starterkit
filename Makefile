.PHONY: help view-all-tables test-component deploy destroy dev-status-blue dev-status-green docker-up docker-down schema-generate schema-validate docker-schema-update docker-tables docker-clear-tables

help: ## Show this help message
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[32mmake %-20s\033[0m %s\n", $$1, $$2}'

### Docker Commands ###
docker-up: ## Start all Docker services
	docker-compose up -d

docker-down: ## Stop all Docker services and remove volumes
	docker-compose down -v


# ddocker exec todo-postgres psql -U todouser -d tododb -c "SELECT * FROM fpa_records;"
# docker exec flow-postgres-1 psql -U flow_user -d flow_local -c "\dt"   

view-all-tables: ## Query each of our tables to see their content and schema
	echo 'These are the tables we are running in docker: '
	echo "\n\n"
	docker exec todo-postgres psql -U todouser -d tododb -c "SELECT * FROM fpa_records;"

# ### Tests 
# test-component: ## Run backend component tests
# 	sh deployment/hooks/testing/test-component.sh 

# ### Cloud Deployments ###
# deploy: ## Deploy the application
# 	sh ./deployment/deploy.sh

# destroy: ## Destroy the deployment
# 	sh ./deployment/destroy.sh

# dev-status-blue: ## Show status of all stacks
# 	sh deployment/hooks/auth/show-stack-status.sh dev blue

# dev-status-green: ## Show status of all stacks
# 	sh deployment/hooks/auth/show-stack-status.sh dev green