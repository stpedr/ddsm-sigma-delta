// ---------------------------------------------------------------------------
// ddsm_ef2_params.vh — FONTE UNICA dos parametros do modulador Error-Feedback
// de 2a ordem (EF2; ver docs/ddsm2-ef2.md).
//
// Contrato SEPARADO das outras arquiteturas.
// Lido pelo RTL/testbench via `include e pelo golden model via
// model/le_params.m('ddsm_ef2'). Nao repita estes valores em outro arquivo.
//
// Arquitetura:
//   v[n] = u[n] - 2*e[n-1] + e[n-2]
//   y[n] = (v[n] >= 0)
//   e[n] = yfb[n] - v[n], com yfb = +/- FS
//   NTF(z) = (1 - z^-1)^2 (declive de 40 dB/dec, 15 dB/oitava de SQNR)
//   STF(z) = z^-1 (latencia deterministica de 1 ciclo com saida registrada)
// ---------------------------------------------------------------------------
`ifndef DDSM_EF2_PARAMS_VH
`define DDSM_EF2_PARAMS_VH

`define DDSM_EF2_W_IN         16    // entrada com sinal, complemento de dois; FS = 2^(W_IN-1)
`define DDSM_EF2_W_E          21    // largura dos registradores de erro e[n] (+/- 32*FS)
`define DDSM_EF2_SAT          1     // 1 = satura os registradores de erro (protecao)
`define DDSM_EF2_FAIXA_PERMIL 900   // faixa de entrada especificada: |u| <= 0,900*FS (|u| <= 29491)

`endif
