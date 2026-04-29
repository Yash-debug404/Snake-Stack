# ─────────────────────────────────────────────────────────────────────────────
# Makefile — Snake Glitch LaTeX Report
#
# Usage:
#   make          Build report.pdf (runs pdflatex twice for TOC/refs)
#   make once     Build report.pdf with a single pdflatex pass
#   make clean    Remove all generated auxiliary files
#   make distclean Remove auxiliary files AND the final PDF
#   make view     Open report.pdf in the default PDF viewer
#   make help     Show this message
# ─────────────────────────────────────────────────────────────────────────────

# ── Variables ─────────────────────────────────────────────────────────────────
MAIN     := report
TEX      := $(MAIN).tex
PDF      := $(MAIN).pdf

# LaTeX engine — override on the command line if needed:
#   make LATEX=lualatex
LATEX    := pdflatex
FLAGS    := -interaction=nonstopmode -halt-on-error

# Auxiliary files produced by LaTeX
AUX_EXTS := aux log toc lof lot out bbl blg fls fdb_latexmk synctex.gz

# ── Default target ─────────────────────────────────────────────────────────────
.PHONY: all
all: $(PDF)

# Two-pass build so the Table of Contents and cross-references resolve correctly
$(PDF): $(TEX)
	@echo ">>> Pass 1: $(LATEX) $(TEX)"
	$(LATEX) $(FLAGS) $(TEX)
	@echo ">>> Pass 2: $(LATEX) $(TEX) (resolving references)"
	$(LATEX) $(FLAGS) $(TEX)
	@echo ">>> Done: $(PDF)"

# ── Single-pass build ──────────────────────────────────────────────────────────
.PHONY: once
once: $(TEX)
	@echo ">>> Single pass: $(LATEX) $(TEX)"
	$(LATEX) $(FLAGS) $(TEX)
	@echo ">>> Done: $(PDF)"

# ── Open PDF ──────────────────────────────────────────────────────────────────
.PHONY: view
view: $(PDF)
	@if command -v xdg-open >/dev/null 2>&1; then \
		xdg-open $(PDF); \
	elif command -v open >/dev/null 2>&1; then \
		open $(PDF); \
	elif command -v evince >/dev/null 2>&1; then \
		evince $(PDF); \
	else \
		echo "No PDF viewer found. Open $(PDF) manually."; \
	fi

# ── Clean auxiliary files only ────────────────────────────────────────────────
.PHONY: clean
clean:
	@echo ">>> Removing auxiliary files..."
	@for ext in $(AUX_EXTS); do \
		rm -f $(MAIN).$$ext; \
	done
	@echo ">>> Clean complete."

# ── Full clean (including PDF) ────────────────────────────────────────────────
.PHONY: distclean
distclean: clean
	@echo ">>> Removing $(PDF)..."
	@rm -f $(PDF)
	@echo ">>> Distclean complete."

# ── Help ──────────────────────────────────────────────────────────────────────
.PHONY: help
help:
	@echo ""
	@echo "Snake Glitch Report — Makefile targets"
	@echo "======================================="
	@echo "  make           Build $(PDF) (two-pass, recommended)"
	@echo "  make once      Build $(PDF) with a single pdflatex pass"
	@echo "  make clean     Remove auxiliary files (.aux .log .toc ...)"
	@echo "  make distclean Remove auxiliary files AND $(PDF)"
	@echo "  make view      Open $(PDF) in the system PDF viewer"
	@echo "  make help      Show this help message"
	@echo ""
	@echo "Override the LaTeX engine:"
	@echo "  make LATEX=lualatex"
	@echo ""
