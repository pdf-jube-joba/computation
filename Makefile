COMPONENT_DIR ?= target/component
WEB_DIR ?= target/web

.PHONY: all components web

all: components
	bash scripts/build-web.sh "$(COMPONENT_DIR)" "$(WEB_DIR)"

components:
	node scripts/build-components.mjs "$(COMPONENT_DIR)"

web:
	bash scripts/build-web.sh "$(COMPONENT_DIR)" "$(WEB_DIR)"
