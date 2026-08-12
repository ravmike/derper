.PHONY: test verify-upstream

test:
	./tests/entrypoint_test.sh
	./tests/dockerfile_test.sh

verify-upstream:
	./scripts/check-upstream.sh
