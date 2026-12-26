PYTHON ?= python3.15
VENV := .venv
PIP := $(VENV)/bin/python -m pip
PYTEST := $(VENV)/bin/pytest
RUFF := $(VENV)/bin/ruff
HASS := $(VENV)/bin/hass

DEV_CONFIG := .dev-config
INTEGRATION := custom_components/weather_plus

.PHONY: help install test lint format build run clean FORCE

.DEFAULT_GOAL := build

help: ## Show this help
	@grep -hE '^[a-zA-Z_-]+:.*?## ' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-10s\033[0m %s\n", $$1, $$2}'

# Reinstall when the venv's pip is missing or broken
ifneq ($(shell $(PIP) --version >/dev/null 2>&1 && echo ok),ok)
$(VENV)/.deps: FORCE
endif

$(VENV)/.deps: requirements_test.txt
	@$(PIP) --version >/dev/null 2>&1 || $(PYTHON) -m venv --clear $(VENV)
	@$(PIP) install --quiet --upgrade pip
	@$(PIP) install --quiet -r requirements_test.txt ruff
	@touch $@

install: $(VENV)/.deps ## Create venv and install dev deps

test: install ## Run pytest
	$(PYTEST) --tb=short

lint: install ## Run ruff (check + format check)
	$(RUFF) check .
	$(RUFF) format --check .

format: install ## Apply ruff autofix and format
	$(RUFF) check --fix .
	$(RUFF) format .

build: lint test ## Run lint and tests

$(DEV_CONFIG)/custom_components:
	@mkdir -p $@

$(DEV_CONFIG)/custom_components/weather_plus: | $(DEV_CONFIG)/custom_components
	@ln -sfn $(CURDIR)/$(INTEGRATION) $@

run: install $(DEV_CONFIG)/custom_components/weather_plus ## Launch a local HA with this integration symlinked
	$(HASS) -c $(DEV_CONFIG)

clean: ## Remove venv, caches, and dev config
	rm -rf $(VENV) $(DEV_CONFIG)
	find . -type d \( -name __pycache__ -o -name .pytest_cache -o -name .ruff_cache \) -prune -exec rm -rf {} +
