# tb/Makefile — cocotb runner para ddsm1, ddsm2, ddsm_mash111 e ddsm_ef2
SIM ?= icarus
TOPLEVEL_LANG ?= verilog

REPOROOT := $(abspath $(dir $(lastword $(MAKEFILE_LIST)))/..)

ifeq ($(ORDER),3)
  VERILOG_SOURCES = $(REPOROOT)/rtl/ddsm_mash111.v
  TOPLEVEL = ddsm_mash111
  MODULE = test_ddsm_mash111
  COMPILE_ARGS += -I$(REPOROOT)/rtl
else ifeq ($(ORDER),ef2)
  VERILOG_SOURCES = $(REPOROOT)/rtl/ddsm_ef2.v
  TOPLEVEL = ddsm_ef2
  MODULE = test_ddsm_ef2
  COMPILE_ARGS += -I$(REPOROOT)/rtl
else ifeq ($(ORDER),2)
  VERILOG_SOURCES = $(REPOROOT)/rtl/ddsm2.v
  TOPLEVEL = ddsm2
  MODULE = test_ddsm2
  COMPILE_ARGS += -I$(REPOROOT)/rtl
else
  VERILOG_SOURCES = $(REPOROOT)/rtl/ddsm1.v
  TOPLEVEL = ddsm1
  MODULE = test_ddsm1
  COMPILE_ARGS += -I$(REPOROOT)/rtl
endif

SIM_BUILD ?= sim_build_$(TOPLEVEL)

COCOTB_MAKEFILES ?= $(shell cocotb-config --makefiles 2>/dev/null || ~/.local/bin/cocotb-config --makefiles)
include $(COCOTB_MAKEFILES)/Makefile.sim
