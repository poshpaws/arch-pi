DIAGRAMS_DIR := diagrams
MMD_SOURCES := $(wildcard $(DIAGRAMS_DIR)/*.mmd)
PY_SOURCES := $(wildcard $(DIAGRAMS_DIR)/*.py)
MMD_IMAGES := $(MMD_SOURCES:.mmd=.svg)
PY_IMAGES := $(PY_SOURCES:.py=.png)

.PHONY: diagrams clean

diagrams: $(MMD_IMAGES) $(PY_IMAGES)

$(DIAGRAMS_DIR)/%.svg: $(DIAGRAMS_DIR)/%.mmd
	seb -i $< -o $@

$(DIAGRAMS_DIR)/%.png: $(DIAGRAMS_DIR)/%.py
	cd $(DIAGRAMS_DIR) && uv run python $(notdir $<)

clean:
	rm -f $(DIAGRAMS_DIR)/*.svg $(DIAGRAMS_DIR)/*.png
