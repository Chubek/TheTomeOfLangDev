ROOT := ..
BUILD := $(ROOT)/build/xenusynth
BIN := $(BUILD)/xenusynth
CRYSTAL ?= crystal
SOURCES := $(shell find src -name '*.cr')

.PHONY: all check spec clean

all: $(BIN)

$(BIN): $(SOURCES) shard.yml
	mkdir -p $(BUILD)
	$(CRYSTAL) build src/xenusynth.cr -o $(BIN) --release

check: $(BIN)
	cd $(ROOT) && BIN=build/xenusynth/xenusynth sh xenusynth/check.sh

spec:
	$(CRYSTAL) spec

clean:
	rm -rf $(BUILD)
