.PHONY: check format lint test resources app-check release

check: lint resources test app-check
	git diff --check

format:
	python3 Scripts/build-localization-test-resources.py
	python3 Scripts/generate-fixtures.py
	swift format format --in-place --recursive Sources Tests Probes

lint:
	swift format lint --strict --recursive Sources Tests Probes

resources:
	python3 Scripts/build-localization-test-resources.py --check
	python3 Scripts/generate-fixtures.py --check

test:
	swift test

app-check:
	sh Scripts/check-app.sh

release:
	sh Scripts/release.sh
