BINARY_NAME = server-pulse
BUILD_DIR   = dist/build
VERSION     = 1.0.0

.PHONY: all build-amd64 build-arm64 package clean

all: build-amd64 build-arm64 package

build-amd64:
	mkdir -p $(BUILD_DIR)
	GOOS=linux GOARCH=amd64 CGO_ENABLED=0 \
		go build -trimpath -ldflags="-s -w -X main.Version=$(VERSION)" \
		-o $(BUILD_DIR)/$(BINARY_NAME)-linux-amd64 ./cmd/$(BINARY_NAME)

build-arm64:
	mkdir -p $(BUILD_DIR)
	GOOS=linux GOARCH=arm64 CGO_ENABLED=0 \
		go build -trimpath -ldflags="-s -w -X main.Version=$(VERSION)" \
		-o $(BUILD_DIR)/$(BINARY_NAME)-linux-arm64 ./cmd/$(BINARY_NAME)

package:
	cd dist && zip -r build/$(BINARY_NAME)-$(VERSION).zip \
		config.avx setup.sh uninstall.sh hooks/ build/$(BINARY_NAME)-linux-*

clean:
	rm -rf $(BUILD_DIR)
