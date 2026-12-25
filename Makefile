.PHONY: fmt validate new-brand
fmt:
	terraform fmt -recursive
validate:
	terraform -chdir=terraform/environments/prod init -backend=false
	terraform -chdir=terraform/environments/prod validate
new-brand:
	python scripts/new-brand.py --slug "$(SLUG)" --domain "$(DOMAIN)"
