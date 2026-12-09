# Edge UPF lab. Run the targets on the node named in the target.
#   make upf   on the UPF Pi  (Pi 4)
#   make cp    on the CP node (Pi 5, or any Debian/Ubuntu machine)
#   make e2e   on the CP node, after both are up

.PHONY: help upf upf-verify cp e2e lint

help:
	@grep -E '^[a-z-]+:.*##' $(MAKEFILE_LIST) | awk -F':.*## ' '{printf "  %-12s %s\n", $$1, $$2}'

upf: ## Edge UPF node: preflight, deps, build Open5GS, configure, install service, verify
	scripts/00-preflight.sh upf
	scripts/01-install-deps.sh
	scripts/02-build-open5gs.sh
	scripts/03-configure-upf.sh
	scripts/04-install-upf-service.sh
	scripts/verify-upf.sh

upf-verify: ## Edge UPF node: checks only
	scripts/verify-upf.sh

cp: ## Control plane node: Open5GS 5GC (no UPF), MongoDB, UERANSIM, test subscriber
	scripts/00-preflight.sh cp
	scripts/01-install-deps.sh
	scripts/02-build-open5gs.sh
	scripts/cp/10-setup-mongo.sh
	scripts/cp/11-configure-cp.sh
	scripts/cp/20-build-ueransim.sh
	scripts/cp/21-configure-ueransim.sh
	scripts/cp/13-add-subscriber.sh
	scripts/cp/12-install-cp-services.sh

e2e: ## Control plane node: UE registers, PDU session via the edge UPF, ping 8.8.8.8
	scripts/cp/30-e2e-test.sh

lint: ## shellcheck all scripts
	shellcheck -x scripts/*.sh scripts/lib/*.sh scripts/cp/*.sh
