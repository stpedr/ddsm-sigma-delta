# Makefile — DDSM (1a ordem, 2a ordem CIFB, 2a ordem EF, 3a ordem MASH 1-1-1)
#
# 1a ordem:
#   make          -> compila e roda a comparacao bit a bit (senoide)
#   make dc       -> comparacao bit a bit dos vetores DC da 1a ordem
#   make lint     -> lint da 1a ordem com Verilator
#   make synth    -> sintese exploratoria da 1a ordem com Yosys
#
# 2a ordem (CIFB):
#   make run2     -> compila e roda a comparacao bit a bit (senoide)
#   make dc2      -> comparacao bit a bit de todos os vetores da 2a ordem
#   make lint2    -> lint da 2a ordem com Verilator
#   make synth2   -> sintese exploratoria da 2a ordem com Yosys
#   make test2    -> bateria completa da 2a ordem (lint, run2, dc2, synth2, cocotb2)
#
# 2a ordem (Error-Feedback - EF2):
#   make run_ef2   -> compila e roda a comparacao bit a bit (senoide)
#   make dc_ef2    -> comparacao bit a bit de todos os vetores EF2
#   make lint_ef2  -> lint de EF2 com Verilator
#   make synth_ef2 -> sintese exploratoria de EF2 com Yosys
#   make test_ef2  -> bateria completa de EF2 (lint, run_ef2, dc_ef2, synth_ef2, cocotb_ef2)
#
# 3a ordem (MASH 1-1-1):
#   make run3     -> compila e roda a comparacao bit a bit (senoide)
#   make dc3      -> comparacao bit a bit de todos os vetores do MASH 1-1-1
#   make lint3    -> lint do MASH 1-1-1 com Verilator
#   make synth3   -> sintese exploratoria do MASH 1-1-1 com Yosys
#   make test3    -> bateria completa do MASH 1-1-1 (lint, run3, dc3, synth3, cocotb3)
#
# Golden model (Octave, sem MATLAB):
#   make imagem-octave        -> constroi a imagem ddsm-octave:local (env/Dockerfile)
#   env/octave.sh <comando>   -> roda um script de model/ na imagem

INC    := -Irtl

# 1a ordem
RTL1   := rtl/ddsm1.v
PARAMS1:= rtl/ddsm1_params.vh
TB1    := tb/tb_ddsm1.v
SIM1   := sim/sim
VCD1   := sim/tb_ddsm1.vcd

# 2a ordem CIFB
RTL2   := rtl/ddsm2.v
PARAMS2:= rtl/ddsm2_params.vh
TB2    := tb/tb_ddsm2.v
SIM2   := sim/sim2
VCD2   := sim/tb_ddsm2.vcd

# 2a ordem Error-Feedback (EF2)
RTL_EF2    := rtl/ddsm_ef2.v
PARAMS_EF2 := rtl/ddsm_ef2_params.vh
TB_EF2     := tb/tb_ddsm_ef2.v
SIM_EF2    := sim/sim_ef2
VCD_EF2    := sim/tb_ddsm_ef2.vcd

# 3a ordem (MASH 1-1-1)
RTL3   := rtl/ddsm_mash111.v
PARAMS3:= rtl/ddsm_mash111_params.vh
TB3    := tb/tb_ddsm_mash111.v
SIM3   := sim/sim3
VCD3   := sim/tb_ddsm_mash111.vcd

.PHONY: all run dc rampa lint synth wave \
        run2 dc2 rampa2 lint2 synth2 test2 wave2 \
        run_ef2 dc_ef2 rampa_ef2 lint_ef2 synth_ef2 test_ef2 wave_ef2 cocotb_ef2 \
        run3 dc3 rampa3 lint3 synth3 test3 wave3 \
        cocotb cocotb2 cocotb3 clean imagem-octave

all: run

# --- 1a ordem ---
$(SIM1): $(RTL1) $(TB1) $(PARAMS1)
	@mkdir -p sim
	iverilog -g2005 $(INC) -o $(SIM1) $(TB1) $(RTL1)

run: $(SIM1)
	cd sim && ./sim

rampa: $(SIM1)
	cd sim && ./sim +VEC=vetores_rampa.txt

dc: $(SIM1)
	@cd sim && ok=0; tot=0; \
	for v in vetores_dc_*.txt; do \
	  tot=$$((tot+1)); \
	  ./sim +VEC=$$v | grep -E "resultado|comparadas|divergencias|primeira|overflow|densidade|>>>"; \
	  ./sim +VEC=$$v | grep -q "RTL BATE" && ok=$$((ok+1)); \
	done; \
	echo "=== $$ok de $$tot vetores DC batem bit a bit ==="; \
	test $$ok -eq $$tot

lint:
	verilator --lint-only -Wall $(INC) $(RTL1)

synth:
	yosys -p "read_verilog $(INC) $(RTL1); synth -top ddsm1; stat"

cocotb:
	make -C tb clean && make -C tb

wave: $(VCD1)
	gtkwave $(VCD1) &

# --- 2a ordem CIFB ---
$(SIM2): $(RTL2) $(TB2) $(PARAMS2)
	@mkdir -p sim
	iverilog -g2005 $(INC) -o $(SIM2) $(TB2) $(RTL2)

run2: $(SIM2)
	cd sim && ./sim2

rampa2: $(SIM2)
	cd sim && ./sim2 +VEC=vetores_ddsm2_rampa.txt

dc2: $(SIM2)
	@cd sim && ok=0; tot=0; \
	for v in vetores_ddsm2_*.txt; do \
	  tot=$$((tot+1)); \
	  ./sim2 +VEC=$$v | grep -E "resultado|comparadas|divergencias|primeira|overflow|densidade|>>>"; \
	  ./sim2 +VEC=$$v | grep -q "RTL BATE" && ok=$$((ok+1)); \
	done; \
	echo "=== $$ok de $$tot vetores da 2a ordem batem bit a bit ==="; \
	test $$ok -eq $$tot

lint2:
	verilator --lint-only -Wall $(INC) $(RTL2)

synth2:
	yosys -p "read_verilog $(INC) $(RTL2); synth -top ddsm2; stat"

cocotb2:
	make -C tb clean && make -C tb ORDER=2

test2: lint2 run2 dc2 synth2 cocotb2

wave2: $(VCD2)
	gtkwave $(VCD2) &

# --- 2a ordem Error-Feedback (EF2) ---
$(SIM_EF2): $(RTL_EF2) $(TB_EF2) $(PARAMS_EF2)
	@mkdir -p sim
	iverilog -g2005 $(INC) -o $(SIM_EF2) $(TB_EF2) $(RTL_EF2)

run_ef2: $(SIM_EF2)
	cd sim && ./sim_ef2

rampa_ef2: $(SIM_EF2)
	cd sim && ./sim_ef2 +VEC=vetores_ef2_rampa.txt

dc_ef2: $(SIM_EF2)
	@cd sim && ok=0; tot=0; \
	for v in vetores_ef2*.txt; do \
	  tot=$$((tot+1)); \
	  ./sim_ef2 +VEC=$$v | grep -E "resultado|comparadas|divergencias|primeira|overflow|densidade|>>>"; \
	  ./sim_ef2 +VEC=$$v | grep -q "RTL BATE" && ok=$$((ok+1)); \
	done; \
	echo "=== $$ok de $$tot vetores do EF2 batem bit a bit ==="; \
	test $$ok -eq $$tot

lint_ef2:
	verilator --lint-only -Wall $(INC) $(RTL_EF2)

synth_ef2:
	yosys -p "read_verilog $(INC) $(RTL_EF2); synth -top ddsm_ef2; stat"

cocotb_ef2:
	make -C tb clean && make -C tb ORDER=ef2

test_ef2: lint_ef2 run_ef2 dc_ef2 synth_ef2 cocotb_ef2

wave_ef2: $(VCD_EF2)
	gtkwave $(VCD_EF2) &

# --- 3a ordem (MASH 1-1-1) ---
$(SIM3): $(RTL3) $(TB3) $(PARAMS3)
	@mkdir -p sim
	iverilog -g2005 $(INC) -o $(SIM3) $(TB3) $(RTL3)

run3: $(SIM3)
	cd sim && ./sim3

rampa3: $(SIM3)
	cd sim && ./sim3 +VEC=vetores_mash111_rampa.txt

dc3: $(SIM3)
	@cd sim && ok=0; tot=0; \
	for v in vetores_mash111_*.txt; do \
	  tot=$$((tot+1)); \
	  ./sim3 +VEC=$$v | grep -E "resultado|comparadas|divergencias|primeira|overflow|>>>"; \
	  ./sim3 +VEC=$$v | grep -q "RTL BATE" && ok=$$((ok+1)); \
	done; \
	echo "=== $$ok de $$tot vetores do MASH 1-1-1 batem bit a bit ==="; \
	test $$ok -eq $$tot

lint3:
	verilator --lint-only -Wall $(INC) $(RTL3)

synth3:
	yosys -p "read_verilog $(INC) $(RTL3); synth -top ddsm_mash111; stat"

cocotb3:
	make -C tb clean && make -C tb ORDER=3

test3: lint3 run3 dc3 synth3 cocotb3

wave3: $(VCD3)
	gtkwave $(VCD3) &

imagem-octave:
	docker build -t ddsm-octave:local env

clean:
	rm -rf sim/sim sim/sim2 sim/sim3 sim/sim_ef2 sim/*.vcd
