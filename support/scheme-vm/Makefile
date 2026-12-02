CC ?= cc
S7_DIR ?= ../../S7
BUILD_DIR ?= build

.PHONY: all check

all: $(BUILD_DIR)/scheme-vm

$(BUILD_DIR)/scheme-vm: runner.c mus-config.h $(S7_DIR)/s7.c $(S7_DIR)/s7.h
	mkdir -p "$(@D)"
	$(CC) $(CPPFLAGS) $(CFLAGS) -std=gnu11 -I"$(S7_DIR)" -I. runner.c \
	    "$(S7_DIR)/s7.c" $(LDFLAGS) -lm -ldl -o "$@"

check: $(BUILD_DIR)/scheme-vm
	CC="$(CC)" sh tests/check.sh "$(BUILD_DIR)/scheme-vm"
