# Usa ">" como prefixo de receita para evitar problemas com TAB ao copiar/colar
.RECIPEPREFIX := >

CXX      ?= g++
CXXFLAGS ?= -O3
LDLIBS   := -lcairo

# No Windows, os programas terminam em .exe
ifeq ($(OS),Windows_NT)
EXE := .exe
endif

all: build/baseline$(EXE) build/proposto$(EXE)

# Código original do artigo, sem modificações
build/baseline$(EXE): algoritmo_baseline/agbn-serial.cpp algoritmo_baseline/common.h algoritmo_baseline/2048.h
> @mkdir -p build
> $(CXX) $(CXXFLAGS) -o $@ $< $(LDLIBS)

# Nossa versão (-fopenmp habilita o modo paralelo -P com várias threads)
build/proposto$(EXE): algoritmo_proposto/agbn-serial.cpp algoritmo_proposto/common.h algoritmo_proposto/2048.h
> @mkdir -p build
> $(CXX) $(CXXFLAGS) -fopenmp -o $@ $< $(LDLIBS)

clean:
> rm -rf build

.PHONY: all clean
