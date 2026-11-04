// ---------------------------------------------------------------------------
// ddsm_mash111_params.vh — FONTE UNICA dos parametros do modulador MASH 1-1-1
// de 3a ordem (ver docs/ddsm3-mash111.md).
//
// Contrato SEPARADO do da 1a ordem (ddsm1_params.vh) e da 2a ordem (ddsm2_params.vh).
// Lido pelo RTL/testbench via `include e pelo golden model via
// model/le_params.m('ddsm_mash111'). Nao repita estes valores em outro arquivo.
//
// Arquitetura:
//   Tres estagios de 1a ordem em cascata pipelinada com DCL:
//   Estagio 1: w1 <- w1 + din  - fb1 (fb1 = +FS se y1=1, -FS se y1=0)
//   Estagio 2: w2 <- w2 + (w1 - fb1) - fb2
//   Estagio 3: w3 <- w3 + (w2 - fb2) - fb3
//   DCL: S_DCL(z) = z^-2 * S1(z) + z^-1 * (1 - z^-1) * S2(z) + (1 - z^-1)^2 * S3(z)
//   Saida DCL: palavra de 4 bits com sinal em [-7, +7] (niveis impares).
//
// Estabilidade incondicional em toda a faixa de entrada [-FS, +FS-1].
// Excursao maxima de todos os acumuladores comprovadamente <= 2.0*FS (65536 LSB).
// ---------------------------------------------------------------------------
`ifndef DDSM_MASH111_PARAMS_VH
`define DDSM_MASH111_PARAMS_VH

`define DDSM_MASH111_W_IN   16   // entrada com sinal, complemento de dois; FS = 2^(W_IN-1)
`define DDSM_MASH111_GUARD  2    // bits de guarda em cada estagio: W_ACC = W_IN + GUARD = 18
`define DDSM_MASH111_W_ACC  18   // largura de cada um dos tres acumuladores (w1, w2, w3)
`define DDSM_MASH111_W_OUT  4    // largura da saida da DCL com sinal (faixa [-7, +7])
`define DDSM_MASH111_SAT    1    // protecao preventiva contra overflow

`endif
