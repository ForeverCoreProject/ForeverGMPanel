# ForeverGMPanel - a WoW Forever addon from Karrz's bot tree, packaged for the TrinityForeverCore launcher. Nothing to compile.
#   make package          dist/ForeverGMPanel-<version>.zip
#   make check            package, then check the zip the way the launcher's website reads it
#   make sync REF=<ref>   merge upstream's changes since UPSTREAM's REF (three-way; keeps our edits)
#   make clean            remove dist/ and build/

VERSION ?= 0.0.0-dev
ZIP := ForeverGMPanel
FOLDERS := ForeverGMPanel

.PHONY: package check test sync clean print-zip

package:
	tools/package.sh $(VERSION) $(ZIP) $(FOLDERS)

check: package
	tools/check.sh dist/$(ZIP)-$(VERSION).zip $(FOLDERS)

test: check

sync:
	@test -n "$(REF)" || { echo "usage: make sync REF=<commit or branch of upstream, e.g. forever-bots>" >&2; exit 1; }
	tools/sync.sh $(REF)

print-zip:
	@echo $(ZIP)

clean:
	rm -rf dist build
