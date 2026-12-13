.PHONY: fetch clean lint

SHELL := /bin/bash
SCRIPT := ./fetch.sh
RUN_DATE ?= $(shell date +%F)

fetch:
	$(SCRIPT) "$(RUN_DATE)"

lint:
	shellcheck $(SCRIPT)

clean:
	rm -rf ./data/raw