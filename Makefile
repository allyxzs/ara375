# Makefile do ARA 375 — Emparelhamento estável e mercados de dois lados em Elm.
# Usa ~/elm-ara375/elm (binário oficial local) se existir; senão, elm do PATH.

ELM_LOCAL := $(HOME)/elm-ara375/elm
ifneq ($(wildcard $(ELM_LOCAL)),)
ELM := $(ELM_LOCAL)
export ELM_HOME := $(HOME)/elm-ara375/elm-home
else
ELM ?= elm
endif

.PHONY: build test demo grafico serve clean

build: build/main.js

build/main.js: src/Main.elm src/Emparelhamento.elm elm.json
	mkdir -p build
	$(ELM) make src/Main.elm --optimize --output=build/main.js

test: build
	sh tests/testes.sh

demo: build
	./bin/ara375 demo

grafico: build
	./bin/ara375 grafico > assets/grafico.svg

serve: build
	python3 src/servidor.py 3750

clean:
	rm -rf build elm-stuff
