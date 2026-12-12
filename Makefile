# Overseer - a World of Warcraft addon; nothing to compile.
#   make test      headless tests (Lua 5.1+ with a stubbed WoW API)
#   make install   link this checkout into the game's AddOns folder (set WOW_ADDONS)
#   make package   dist/Overseer-<version>.zip, ready to unzip into AddOns
#   make data      regenerate Data/*.lua from the world database and the client's DB2 files (tools/gendata.py)

VERSION := $(shell awk '/^.. Version:/ { print $$3 }' Overseer.toc)
LUA ?= lua

.PHONY: test check install package data clean

test:
	$(LUA) tests/run.lua .

check: test

install:
	@test -n "$(WOW_ADDONS)" || { echo "Set WOW_ADDONS to the game's Interface/AddOns folder"; exit 1; }
	ln -sfn "$(CURDIR)" "$(WOW_ADDONS)/Overseer"

package:
	rm -rf dist && mkdir -p dist/Overseer
	cp -R Overseer.toc Bindings.xml LICENSE README.md Core Data UI Screens Media dist/Overseer/
	cd dist && zip -qr Overseer-$(VERSION).zip Overseer
	@echo dist/Overseer-$(VERSION).zip

data:
	python3 -I tools/gendata.py

clean:
	rm -rf dist
