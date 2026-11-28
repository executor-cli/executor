###############################################################
############################ Variables ########################
###############################################################

CURRENT_DIR=$(shell pwd)

# the := not consider export variable instead of ?=
# the := is only consider the variable inside the make file
# or when use `make build_inside_docker SWIFT_VERSION=swift:5.10
# the ?= consider external environment variable
DOCKER_SWIFT_VERSION ?= swift:6.1
DOCKER_EXECUTABLE_VERSION ?= "registry.gitlab.com/intech-consulting-app/shared/executor:0.22.1"
HOSTING_BASE_PATH ?= ""
OUTPUT_PATH ?= ""
DERIVED_DATA_PATH ?= "DerivedData"
GITLAB_PROJECT_ID ?= "59401085"
GITLAB_API_URL ?= "https://gitlab.com"
GITLAB_API_URL_V4 ?= "https://gitlab.com/api/v4"
GITLAB_PROJECT_URL ?= "https://gitlab.com/intech-consulting-app/shared/executor"
SERVER_PORT ?= 8000

###############################################################
##################### Colors Variables ########################
###############################################################

_COLOR_GREEN=\033[1;32m
_COLOR_GREEN_BOLD=\033[1;32m
_COLOR_RED=\033[0;31m
_COLOR_BLUE=\033[0;34m
_COLOR_END=\033[0m

###############################################################
######################### Defaults Cmd ########################
###############################################################

.DEFAULT_GOAL= help

help: ## Quick help
	@echo ""
	@echo "Usage:"
	@echo "    make $(_COLOR_GREEN_BOLD)<target>$(_COLOR_END)"
	@echo ""
	@echo "Target:"
	@grep -h -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "    $(_COLOR_GREEN_BOLD)%-30s$(_COLOR_END) %s\n", $$1, $$2}'
	@echo ""

###############################################################
########################## Mise CLI ###########################
###############################################################

mise_install:
	mise install -y

mise_activate: mise_install
	mise activate -C $(CURRENT_DIR) bash --shims

###############################################################
########################## Mint CLI ###########################
###############################################################

mint_install: mise_install
		mise exec -- mint bootstrap

mint_bootstrap: mint_install

###############################################################
######################### Run Linter ##########################
###############################################################

format: mise_install
	mise run format

check_format: mise_install
	mise run check_format

check_documentation: mise_install
	mise run check_code_documentation

check_code: mise_install
	mise run check_code

check_match_dry_run: ## Manually verify `security match --dry-run` against live sources (override SOURCE, TYPE, APPLE_BUNDLE_ID, REMOTE_BUNDLE_ID)
	@./Scripts/check_match_dry_run.sh \
		--source "$${SOURCE:-both}" \
		--type "$${TYPE:-Development}" \
		--apple-bundle-id "$${APPLE_BUNDLE_ID:-fr.intech-consulting.markpages}" \
		--remote-bundle-id "$${REMOTE_BUNDLE_ID:-markpages}"

check_match_install_p12: ## Manually verify `security match install --p12-password` (remote-storage only) — happy path + missing-flag guard (override BUNDLE_ID, TYPE)
	@./Scripts/check_match_install_p12.sh \
		--bundle-id "$${BUNDLE_ID:-markpages}" \
		--type "$${TYPE:-AppStore}"

check_match_s3_fetch: ## Manually verify `security match install remote-storage` fetches certs + profiles into a throwaway custom keychain across iOS, macOS, and iOS+macOS scenarios (override REMOTE_BUNDLE_ID, TYPE)
	@./Scripts/check_match_s3_fetch.sh \
		--bundle-id "$${REMOTE_BUNDLE_ID:-markpages}" \
		--type "$${TYPE:-Development}"

check_deploy_apple_credentials: ## Manually verify `deploy apple-token resolve` for flag, env-var, and legacy fastlane.json resolution paths
	@./Scripts/check_deploy_apple_credentials.sh

check_keychain: ## Manually verify `security keychain` lifecycle (create/unlock/import/find/lock/delete) against a throwaway keychain
	@./Scripts/check_keychain.sh

check_keychain_list_certs: ## Manually verify `security keychain list-certs` against a real existing keychain (override NAME, PASSWORD)
	@./Scripts/check_keychain_list_certs.sh \
		--name "$${NAME:?set NAME=<keychain-stem>, e.g. NAME=login}" \
		--password "$${PASSWORD:?set PASSWORD=<keychain-password>}"

check_deploy_dry_run: ## Manually verify `deploy dry-run`: missing keychain, empty keychain, untrusted self-signed cert, bad password
	@./Scripts/check_deploy_dry_run.sh

check_completion: ## Manually verify `executor completion <shell>` for zsh, bash, fish
	@./Scripts/check_completion.sh

install_completion: ## Install shell completion for $$SHELL_NAME (defaults to current $$SHELL); pass SHELL_NAME=zsh|bash
	@./Scripts/install_completion.sh "$${SHELL_NAME:-}"

###############################################################
########################## Run tests ##########################
###############################################################

build:
	swift build
	swift build --show-bin-path

build_release:
	swift build --package-path $(DERIVED_DATA_PATH) -c release
	swift build --package-path $(DERIVED_DATA_PATH) --show-bin-path -c release

build_documentations:
	mise exec -- mint run executor xcodebuild docc\
        --platform macOS\
	    --derived-data ".build"\
		--hosting-base-path "$(HOSTING_BASE_PATH)"\
		--filter-scheme "ArchiveKit"\
		--filter-scheme "CodeCoverage"\
		--filter-scheme "DeployKit"\
		--filter-scheme "DestinationDevices"\
		--filter-scheme "executor"\
		--filter-scheme "ExecutorCore"\
		--filter-scheme "LoggingKitWrapper"\
		--filter-scheme "SecurityKit"\
		--filter-scheme "SemanticVersionKit"\
		--filter-scheme "SwiftPackage"\
		--filter-scheme "SwiftPackageDescription"\
		--filter-scheme "TestReport"\
		--filter-scheme "XcodeBuild"\
		--output-path "$(OUTPUT_PATH)"\
		--verbose

build_documentations_beta:
	mise exec -- mint run executor xcodebuild docc-multiplatform\
	    --enable-clining\
		--platform macOS\
		--derived-data ".build"\
		--hosting-base-path "$(HOSTING_BASE_PATH)"\
		--filter-scheme "executor"\
		--output-path "$(OUTPUT_PATH)"\
		--verbose

###############################################################
######################## Docker build #########################
###############################################################

build_docker_development_image: ## Build optimized docker image for testing
	docker build -f Dockerfile -t executor:develop .

build_docker_remote_image: ## Test the optimized docker image
	@echo "Testing executor:optimized image..."
	docker run --rm $(DOCKER_EXECUTABLE_VERSION) executor --help
	@echo "\n$(_COLOR_GREEN)✓ Image test passed$(_COLOR_END)"

build_inside_docker:
	docker run --rm --privileged --network=host\
        --volume "$(CURRENT_DIR):/build"\
        --workdir "/build"\
        $(DOCKER_SWIFT_VERSION)\
        sh -c 'rm -rf .build && swift build'

build_executable:
	mise exec -- mint run executor swift export executable $(CONTAINER_BUILD_NAME)\
        --scheme "executor"\
        --export-archive-path .\
        --bundle-id "fr.intech-consulting"\
        --verbose

###############################################################
########################## Run tests ##########################
###############################################################

test-local: mint_bootstrap ## Run test
	mise exec -- mint run executor swift test --disable-swift-testing --enable-code-coverage
	mise exec -- mint run executor test report --report-for-type swift ./

test: ## Run test locally
	@echo "$(_COLOR_BLUE)run swift tests...$(_COLOR_END)"; \
	mise exec -- mint run executor swift test --enable-code-coverage; \
	TEST_EXIT=$$?; \
	if [ $$TEST_EXIT -eq 0 ]; then \
		echo "$(_COLOR_GREEN)✓ swift tests complete$(_COLOR_END)"; \
		echo "$(_COLOR_BLUE)run coverage swift...$(_COLOR_END)"; \
		mise exec -- mint run executor coverage swift --verbose; \
		echo "$(_COLOR_GREEN)✓ coverage complete$(_COLOR_END)"; \
	else \
		echo "$(_COLOR_RED)✗ swift tests failed$(_COLOR_END)"; \
	fi; \
	echo "$(_COLOR_BLUE)run test report...$(_COLOR_END)"; \
	mise exec -- mint run executor test report --report-for-type swift ./; \
	exit $$TEST_EXIT

test_docker_local:
	docker run --rm --privileged --network=host --interactive --tty\
	    --volume "$(HOME)/.ssh:/home/user/.ssh:ro"\
	    --volume "$SSH_AUTH_SOCK:/ssh-agent"\
		--env SSH_AUTH_SOCK=/ssh-agent\
	    --volume "$(CURRENT_DIR):/build"\
		--workdir "/build"\
		$(DOCKER_SWIFT_VERSION)\
		sh -c 'rm -rf .build && swift test'

test_docker_ssh:
	docker run --rm --privileged --network=host --interactive --tty\
        --volume "$(HOME)/.ssh:/tmp/.ssh-host:ro"\
        --volume "$(CURRENT_DIR):/build"\
        --workdir "/build"\
        $(DOCKER_SWIFT_VERSION)\
        sh -c 'mkdir -p /root/.ssh && cp -r /tmp/.ssh-host/* /root/.ssh/ && chmod 700 /root/.ssh && chmod 600 /root/.ssh/id_* && ssh -o StrictHostKeyChecking=accept-new -T git@gitlab.com'

start_documentation_server:
	python3 -m http.server -d public $(SERVER_PORT)

###############################################################
###################### Run Gitlab-CLI #########################
###############################################################

labels_create: mint_bootstrap ## Create or update labels on gitlab.com
	mise exec -- mint run gitlab-cli labels create\
	    --project-id $(GITLAB_PROJECT_ID)\
		--api-url $(GITLAB_API_URL)\
		--access-token $(GITLAB_API_TOKEN)\
	    --force

###############################################################
######################## Git Worktree #########################
###############################################################

worktree_add: ## Create a sibling git worktree (BRANCH=<name> [BASE=<ref>])
	@./Scripts/worktree.sh add \
		--branch "$${BRANCH:?BRANCH is required, e.g. BRANCH=feature/foo}" \
		--base "$${BASE:-main}"

worktree_list: ## List git worktrees attached to this repo
	@./Scripts/worktree.sh list

worktree_remove: ## Remove a sibling git worktree (BRANCH=<name> [FORCE=1])
	@FORCE="$${FORCE:-0}" ./Scripts/worktree.sh remove \
		--branch "$${BRANCH:?BRANCH is required, e.g. BRANCH=feature/foo}"

worktree_prune: ## Prune stale git worktree administrative files
	@./Scripts/worktree.sh prune
