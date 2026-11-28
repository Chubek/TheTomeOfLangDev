# SysML tutorial implementation. All generated files go below ../build/sysml.
CC       ?= cc
CFLAGS   ?= -std=c11 -Wall -Wextra -g -O2
CPPFLAGS ?= -Iinclude
LDFLAGS  ?=
LDLIBS   ?=

BUILD_DIR := ../build/sysml
SRC       := $(sort $(wildcard src/*.c))

OBJ       := $(patsubst src/%.c,$(BUILD_DIR)/%.o,$(SRC))
BIN       := $(BUILD_DIR)/sysml
LIBOBJ    := $(filter-out $(BUILD_DIR)/main.o,$(OBJ))
TESTS     := frontend typecheck eval opt
TEST_BINS := $(addprefix $(BUILD_DIR)/tests/,$(TESTS))
EXAMPLES  := factorial option pointer capstone frontend-tour

.PHONY: all clean test examples

all: $(BIN)

$(BIN): $(OBJ)
	@mkdir -p $(BUILD_DIR)
	$(CC) $(LDFLAGS) -o $@ $(OBJ) $(LDLIBS)

$(BUILD_DIR)/%.o: src/%.c
	@mkdir -p $(BUILD_DIR)
	$(CC) $(CPPFLAGS) $(CFLAGS) -MMD -MP -c $< -o $@

$(BUILD_DIR)/tests/%: tests/%.c $(LIBOBJ) $(wildcard include/*.h)
	@mkdir -p $(@D)
	$(CC) $(CPPFLAGS) $(CFLAGS) $(LDFLAGS) -o $@ $< $(LIBOBJ) $(LDLIBS)

test: $(BIN) $(TEST_BINS)
	@sh tests/run.sh

examples: $(BIN)
	@for name in $(EXAMPLES); do \
		f="examples/$$name.sysml"; \
		echo "== $$f"; $(BIN) "$$f" || exit $$?; \
	done

clean:
	rm -rf $(BUILD_DIR)

-include $(OBJ:.o=.d)
