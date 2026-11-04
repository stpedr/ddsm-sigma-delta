// ---------------------------------------------------------------------------
// ddsm2_params.vh — FONTE UNICA dos parametros do modulador de 2a ordem
// (CIFB, forma inteira de Boser-Wooley; ver docs/ddsm2-cifb.md).
//
// Contrato SEPARADO do da 1a ordem (ddsm1_params.vh), que nao muda.
// Lido pelo RTL/testbench via `include e pelo golden model via
// model/le_params.m('ddsm2'). Nao repita estes valores em outro arquivo.
//
// Laco (y_r = registro de saida, fb = +FS se y_r = 1, -FS se y_r = 0):
//   w1 <- w1 + B1*u  - A1*fb
//   w2 <- w2 + C1*w1 - A2*fb          (w1 ANTES da atualizacao)
//   y_r <- (w2 >= 0)                  (w2 DEPOIS da atualizacao)
// Reset: w1 = w2 = 0, y_r = 0 (realimenta -FS no primeiro ciclo).
// ---------------------------------------------------------------------------
`ifndef DDSM2_PARAMS_VH
`define DDSM2_PARAMS_VH

`define DDSM2_W_IN   16   // entrada com sinal, complemento de dois; FS = 2^(W_IN-1)

// Coeficientes CIFB (inteiros; equivalentes aos ganhos 0,5 de Boser-Wooley)
`define DDSM2_B1     1
`define DDSM2_A1     1
`define DDSM2_C1     1
`define DDSM2_A2     2

// ===========================================================================
// LARGURAS, SATURACAO E FAIXA ESPECIFICADA -- CONTRATO CONGELADO
// Definidos a partir da campanha de estabilidade (docs/ddsm2-cifb.md, secao 3)
// e validados em model/ddsm2_satur.m:
// 1. A saturacao e inativa dentro da faixa especificada |x| <= 0,9 (senoide,
//    DC e rampa; zero divergencias contra o modelo sem saturacao).
// 2. Ausencia de windup: o laco sai da saturacao em numero finito de ciclos
//    (<= 25 ciclos apos sobrecarga extrema em -FS, +FS ou alternancia;
//    destravamento em <= 24 ciclos; nenhum estado de equilibrio saturado).
// 3. Desempenho dentro da faixa rigorosamente identico ao modelo sem saturacao.
// ===========================================================================
`define DDSM2_W_I1   19   // integrador 1, com sinal (+/-8 FS)
`define DDSM2_W_I2   21   // integrador 2, com sinal (+/-32 FS)
`define DDSM2_SAT    1    // 1 = satura os integradores (nunca wrap-around)

// Faixa de entrada ESPECIFICADA, em milesimos de FS: |u| <= 0,900 FS (|u| <= 29491).
// Nao e imposta pelo hardware (a entrada aceita qualquer palavra de W_IN bits);
// fora dela o desempenho nao e garantido e a saturacao protege o laco.
`define DDSM2_FAIXA_PERMIL 900

`endif
