// ---------------------------------------------------------------------------
// ddsm_ef2.v — Modulador sigma-delta digital de 2a ordem Error-Feedback (EF2)
//
// Contrato congelado (valores em ddsm_ef2_params.vh):
//   W_IN bits com sinal, complemento de dois; FS = 2^(W_IN-1)
//   W_E  = 21 bits com sinal (+/- 32 FS) para registradores de erro e[n]
//   SAT  = 1 (saturacao nos registradores de erro, nunca wrap-around)
//   Faixa de entrada recomendada: |u| <= 0,900 FS (|u| <= 29491)
//
// Laco (convencao identica ao golden model model/ddsm_ef2.m):
//   Filtro de erro: He(z) = 2*z^-1 - z^-2
//   v[n]   = u[n] - 2*e[n-1] + e[n-2]
//   y[n]   = (v[n] >= 0)
//   yfb[n] = y[n] ? +FS : -FS
//   e[n]   = sat(yfb[n] - v[n])
//   NTF(z) = 1 - He(z) = (1 - z^-1)^2 (40 dB/dec, 15 dB/oitava de SQNR)
//   STF(z) = z^-1 (latencia deterministica de 1 ciclo com saida registrada)
//
// Reset sincrono, ativo baixo (rst_n = 0):
//   e_d1 <= 0, e_d2 <= 0, y_r <= 0, ovf_r <= 0.
// ---------------------------------------------------------------------------

`include "ddsm_ef2_params.vh"

module ddsm_ef2 #(
    parameter integer W_IN = `DDSM_EF2_W_IN,
    parameter integer W_E  = `DDSM_EF2_W_E,
    parameter integer SAT  = `DDSM_EF2_SAT
)(
    input  wire                    clk,
    input  wire                    rst_n,   // reset sincrono, ativo baixo
    input  wire                    en,      // habilita uma amostra por ciclo
    input  wire signed [W_IN-1:0]  din,
    output wire                    dout,    // bitstream PDM de 1 bit (registrado)
    output wire                    ovf      // pulsa se a saturacao atuou no erro
);

    // Larguras estendidas para operacoes sem overflow intermediario
    localparam integer W_V     = W_E + 3;   // Folga para v = din - 2*e_d1 + e_d2
    localparam integer W_EXT_E = W_V + 1;   // Folga para e = yfb - v

    /* verilator lint_off WIDTHTRUNC */
    localparam signed [W_EXT_E-1:0] FS_POS =  ( {{(W_EXT_E-1){1'b0}}, 1'b1} <<< (W_IN-1) );
    localparam signed [W_EXT_E-1:0] FS_NEG = -( {{(W_EXT_E-1){1'b0}}, 1'b1} <<< (W_IN-1) );

    localparam signed [W_EXT_E-1:0] E_MAX  =  ( {{(W_EXT_E-1){1'b0}}, 1'b1} <<< (W_E-1) ) - 1'sb1;
    localparam signed [W_EXT_E-1:0] E_MIN  = -( {{(W_EXT_E-1){1'b0}}, 1'b1} <<< (W_E-1) );
    /* verilator lint_on WIDTHTRUNC */

    reg signed [W_E-1:0] e_d1;
    reg signed [W_E-1:0] e_d2;
    reg                  y_r;
    reg                  ovf_r;

    // Extensoes de sinal explicitas
    wire signed [W_V-1:0] din_sx = {{(W_V-W_IN){din[W_IN-1]}}, din};
    wire signed [W_V-1:0] e1_sx  = {{(W_V-W_E){e_d1[W_E-1]}},  e_d1};
    wire signed [W_V-1:0] e2_sx  = {{(W_V-W_E){e_d2[W_E-1]}},  e_d2};

    // Filtro FIR de realimentacao de erro: -2*e_d1 + e_d2
    wire signed [W_V-1:0] fir_err = e2_sx - (e1_sx <<< 1);

    // Entrada do quantizador: v[n] = u[n] + fir_err
    wire signed [W_V-1:0] v = din_sx + fir_err;

    // Decisao do quantizador de 1 bit: (v >= 0) <==> bit de sinal == 0
    wire y_comb = ~v[W_V-1];

    // Realimentacao em FS: +FS se y_comb=1, -FS se y_comb=0
    wire signed [W_EXT_E-1:0] yfb = y_comb ? FS_POS : FS_NEG;

    // Erro de quantizacao antes da saturacao: e = yfb - v
    wire signed [W_EXT_E-1:0] v_sx   = {{(W_EXT_E-W_V){v[W_V-1]}}, v};
    wire signed [W_EXT_E-1:0] e_full = yfb - v_sx;

    // Deteccao de saturacao
    wire sat_hi = (e_full > E_MAX);
    wire sat_lo = (e_full < E_MIN);

    wire signed [W_E-1:0] e_sat = sat_hi ? E_MAX[W_E-1:0] :
                                  sat_lo ? E_MIN[W_E-1:0] :
                                           e_full[W_E-1:0];

    wire signed [W_E-1:0] e_nxt = (SAT != 0) ? e_sat : e_full[W_E-1:0];

    // Registradores de erro e saida registrada
    always @(posedge clk) begin
        if (!rst_n) begin
            e_d1  <= {W_E{1'b0}};
            e_d2  <= {W_E{1'b0}};
            y_r   <= 1'b0;
            ovf_r <= 1'b0;
        end else if (en) begin
            e_d1  <= e_nxt;
            e_d2  <= e_d1;
            y_r   <= y_comb;
            ovf_r <= (SAT != 0) ? (sat_hi | sat_lo) : 1'b0;
        end
    end

    assign dout = y_r;
    assign ovf  = ovf_r;

endmodule
