# Package the upstream release with nFPM.
# Override the release with: make VERSION=x.y.z
ifndef VERSION
VERSION := $(shell curl -fsSL https://api.github.com/repos/turbot/steampipe/releases/latest | jq -r .tag_name | sed s/^v//)
endif
FILE = steampipe-$(VERSION)_linux_amd64.tar.gz
URL = https://github.com/turbot/steampipe/releases/download/v$(VERSION)/steampipe_linux_amd64.tar.gz
NFPM_VERSION = v2.49.0
NFPM ?= bin/nfpm
CURL = curl -fsSL

.PHONY: all latest download setup-tools packages clean deb rpm apk
all: packages

latest:
	@echo "$(VERSION)"

$(NFPM):
	GOBIN=$(CURDIR)/bin go install github.com/goreleaser/nfpm/v2/cmd/nfpm@$(NFPM_VERSION)

setup-tools: $(NFPM)

# the file gets its final name only once verified
$(FILE):
	@test -n "$(VERSION)" || { echo "VERSION is empty" >&2; exit 1; }
	$(CURL) -o $@.part "$(URL)"
	d=$$($(CURL) https://api.github.com/repos/turbot/steampipe/releases/tags/v$(VERSION) | jq -re '.assets[] | select(.name == "steampipe_linux_amd64.tar.gz") | .digest') && \
		echo "$${d#sha256:}  $@.part" | sha256sum -c -
	mv $@.part $@

download: $(FILE)

deb rpm apk: $(FILE) $(NFPM)
	rm -rf pkgroot && mkdir pkgroot
	tar -xf $(FILE) -C pkgroot
	VERSION=$(VERSION) $(NFPM) package --packager $@ --target .
	rm -rf pkgroot

packages: deb rpm apk

clean:
	rm -rf *.deb *.rpm *.apk *.part *.minisig pkgroot steampipe-*_linux_amd64.tar.gz
