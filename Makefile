.PHONY: check build

check:
	hadolint Dockerfile
	trivy config --quiet --exit-code 1 .
	actionlint

build:
	docker buildx build --platform linux/amd64,linux/arm64 .
