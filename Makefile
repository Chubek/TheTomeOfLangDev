##
## Makefile — Build system for The Tome of Programming Language Development
##
## Targets:
##   make            — Build build/the-tome-of-langdev.pdf with LuaLaTeX (default)
##   make pdf        — Same as default
##   make xelatex    — Build with XeLaTeX
##   make pdflatex   — Build with pdfLaTeX
##   make watch      — Continuous rebuild on file changes
##   make clean      — Remove auxiliary files
##   make distclean  — Remove all generated files including PDF
##   make index      — Regenerate index only
##   make bib        — Regenerate bibliography only
##   make count      — Count words/pages
##   make chapter-lengths — Measure chapters with Pandoc
##   make lint       — Check for common LaTeX issues
##   make check-expansion — Check chapter content, placement, sources, and new chapter lengths
##   make help       — Show this help
##

.PHONY: all pdf xelatex pdflatex watch clean distclean index bib count chapter-lengths lint check-expansion help

MAIN    := the-tome-of-langdev
CLASS   := $(MAIN).cls
LTX     := $(MAIN).ltx
EXTENSIONS := tome-extensions.ltx tome-native-toolchain.ltx tome-description-languages.ltx tome-alternative-languages.ltx tome-runtime-interfaces.ltx
BUILD_DIR := build
PDF     := $(BUILD_DIR)/$(MAIN).pdf
BIB     := references.bib
SUPPORT := $(wildcard support/*.sty)
CHAPTERS := $(wildcard chapters/*.ltx)
AUROCKS := tome-aurocks.ltx $(wildcard aurocks/chapters/*.ltx) \
           aurocks/DESIGN.md aurocks/README.md
COMPILER_APPENDICES := tome-qsynth.ltx tome-scheme-vm.ltx tome-xenusynth.ltx \
                       $(wildcard qsynth/chapters/*.ltx support/scheme-vm/chapters/*.ltx) \
                       $(wildcard xenusynth/chapters/*.ltx) \
                       xenusynth/README.md \
                       $(shell find xenusynth/src -name '*.cr') \
                       $(wildcard xenusynth/examples/*.xns)
LIBDSL_APPENDIX := tome-libdsl.ltx $(wildcard libdsl/chapters/*.ltx) \
                   libdsl/PLAN.md

## Default engine
LATEXMK := latexmk
ENGINE  := -lualatex

all: pdf

pdf $(PDF): $(LTX) $(EXTENSIONS) $(CLASS) $(SUPPORT) $(CHAPTERS) $(AUROCKS) $(COMPILER_APPENDICES) $(LIBDSL_APPENDIX) $(BIB) .latexmkrc
	$(LATEXMK) $(ENGINE) $(LTX)

xelatex:
	$(LATEXMK) -pdfxe $(LTX)

pdflatex:
	$(LATEXMK) -pdf $(LTX)

watch:
	$(LATEXMK) $(ENGINE) -pvc $(LTX)

clean:
	$(LATEXMK) -c $(LTX)

distclean:
	$(LATEXMK) -C $(LTX)

index:
	cd $(BUILD_DIR) && xindy -M texindy -I xelatex -C utf8 -t $(MAIN).ilg -o $(MAIN).ind $(MAIN).idx

bib:
	biber $(BUILD_DIR)/$(MAIN).bcf

count:
	@echo "=== Word count estimate ==="
	@if command -v detex >/dev/null; then detex $(LTX) | wc -w; \
		else cat $(LTX) $(EXTENSIONS) $(CHAPTERS) | sed 's/\\[^ ]*//g' | wc -w; fi
	@echo "=== Chapter count ==="
	@ls chapters/*.ltx 2>/dev/null | wc -l
	@echo "=== Source file count ==="
	@ls sources/*.txt 2>/dev/null | wc -l

lint:
	@echo "=== Checking for common issues ==="
	@echo "--- Unmatched braces ---"
	@grep -n '[^\\]{' $(LTX) $(CHAPTERS) 2>/dev/null | head -20 || true
	@echo "--- Missing labels ---"
	@grep -n '\\begin{figure}' $(CHAPTERS) 2>/dev/null | while read line; do \
		file=$$(echo "$$line" | cut -d: -f1); \
		line_num=$$(echo "$$line" | cut -d: -f2); \
		if ! sed -n "$${line_num},$$(($${line_num}+20))p" "$$file" | grep -q '\\label{'; then \
			echo "Missing label in $$file:$$line_num"; \
		fi; \
	done || true
	@echo "--- Undefined references ---"
	@mkdir -p $(BUILD_DIR)
	@tmp=$$(mktemp -d $(BUILD_DIR)/lint.XXXXXX) || exit 1; \
		trap 'rm -f "$$tmp/refs.txt" "$$tmp/labels.txt"; rmdir "$$tmp"' EXIT; \
		grep -oh '\\ref{[^}]*}' $(CHAPTERS) 2>/dev/null | sort -u > "$$tmp/refs.txt"; \
		grep -oh '\\label{[^}]*}' $(CHAPTERS) $(LTX) $(EXTENSIONS) 2>/dev/null | sed 's/\\label/\\ref/' | sort -u > "$$tmp/labels.txt"; \
		comm -23 "$$tmp/refs.txt" "$$tmp/labels.txt" | head -20
	@echo "=== Lint complete ==="

chapter-lengths:
	@python3 -B support/chapter_lengths.py

check-expansion:
	python3 -B support/check_expansion.py
	@python3 -B support/chapter_lengths.py --minimum 120 $$(seq 385 429) > /dev/null

help:
	@echo "The Tome of Programming Language Development — Build System"
	@echo "Build output: $(PDF)"
	@echo ""
	@echo "Targets:"
	@echo "  make            Build PDF with LuaLaTeX (default)"
	@echo "  make pdf        Same as default"
	@echo "  make xelatex    Build with XeLaTeX"
	@echo "  make pdflatex   Build with pdfLaTeX"
	@echo "  make watch      Continuous rebuild on file changes"
	@echo "  make clean      Remove auxiliary files"
	@echo "  make distclean  Remove all generated files including PDF"
	@echo "  make index      Regenerate index only"
	@echo "  make bib        Regenerate bibliography only"
	@echo "  make count      Count words and chapters"
	@echo "  make chapter-lengths   Measure chapter plaintext lengths with Pandoc"
	@echo "  make lint       Check for common LaTeX issues"
	@echo "  make check-expansion  Check chapter content, placement, sources, and new chapter lengths"
	@echo "  make help       Show this help"
