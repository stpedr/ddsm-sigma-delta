// ---------------------------------------------------------------------------
// ddsm2.v — Modulador sigma-delta digital de 2a ordem (CIFB, Boser-Wooley)
//
// Contrato congelado (valores em ddsm2_params.vh):
//   W_IN bits com sinal, complemento de dois; FS = 2^(W_IN-1)
//   Coeficientes inteiros: B1 = 1, A1 = 1, C1 = 1, A2 = 2
//   W_I1 = 19 bits com sinal (+/- 8 FS)
//   W_I2 = 21 bits com sinal (+/- 32 FS)
//   SAT  = 1 (saturacao nos dois integradores, nunca wrap-around)
//   Faixa especificada: |u| <= 0,900 FS (|u| <= 29491)
//
// Laco (convencao identica ao golden model ddsm2.m):
//   fb   = y_r ? +FS : -FS
//   w1_n = sat1(w1 + B1*u  - A1*fb)
//   w2_n = sat2(w2 + C1*w1 - A2*fb)       (w1 ANTES da atualizacao)
//   y_r  <= (w2_n >= 0)                    (w2 DEPOIS da atualizacao)
//
// Reset sincrono, ativo baixo (rst_n = 0):
//   w1 <= 0, w2 <= 0, y_r <= 0 (realimenta -FS no primeiro ciclo apos reset).
//
// Latencia: 2 ciclos de clock. A STF e z^(-2).
// ---------------------------------------------------------------------------

`include "ddsm2_params.vh"

module ddsm2 #(
    parameter integer W_IN  = `DDSM2_W_IN,
    parameter integer B1    = `DDSM2_B1,
    parameter integer A1    = `DDSM2_A1,
    parameter integer C1    = `DDSM2_C1,
    parameter integer A2    = `DDSM2_A2,
    parameter integer W_I1  = `DDSM2_W_I1,
    parameter integer W_I2  = `DDSM2_W_I2,
    parameter integer SAT   = `DDSM2_SAT
)(
    input  wire                    clk,
    input  wire                    rst_n,   // reset sincrono, ativo baixo
    input  wire                    en,      // habilita uma amostra por ciclo
    input  wire signed [W_IN-1:0]  din,
    output wire                    dout,    // bitstream PDM de 1 bit
    output wire                    ovf      // pulsa se a saturacao atuou em w1 ou w2
);

    // Larguras estendidas para as somas antes de saturar (evita wrap-around)
    localparam integer W_EXT1 = W_I1 + 2;
    localparam integer W_EXT2 = W_I2 + 2;

    localparam signed [W_EXT1-1:0] I1_MAX =  2**(W_I1-1) - 1;
    localparam signed [W_EXT1-1:0] I1_MIN = -(2**(W_I1-1));

    localparam signed [W_EXT2-1:0] I2_MAX =  2**(W_I2-1) - 1;
    localparam signed [W_EXT2-1:0] I2_MIN = -(2**(W_I2-1));

    // Constantes de realimentacao pré-calculadas com coeficientes A1 e A2
    /* verilator lint_off WIDTHTRUNC */
    localparam signed [W_EXT1-1:0] A1_FS  = A1 <<< (W_IN-1);
    localparam signed [W_EXT2-1:0] A2_FS  = A2 <<< (W_IN-1);
    /* verilator lint_on WIDTHTRUNC */

    reg signed [W_I1-1:0] w1;
    reg signed [W_I2-1:0] w2;
    reg                   y_r;
    reg                   ovf_r;

    // Realimentacao: multiplexadores entre as constantes positivas e negativas
    wire signed [W_EXT1-1:0] a1_fb = y_r ? A1_FS : -A1_FS;
    wire signed [W_EXT2-1:0] a2_fb = y_r ? A2_FS : -A2_FS;

    // Extensoes de sinal explicitas para o Integrador 1
    wire signed [W_EXT1-1:0] w1_sx   = {{(W_EXT1-W_I1){w1[W_I1-1]}}, w1};
    wire signed [W_EXT1-1:0] din_sx1 = {{(W_EXT1-W_IN){din[W_IN-1]}}, din};

    // Soma estendida do Integrador 1: w1 + B1*din - A1*fb (com B1 = 1)
    wire signed [W_EXT1-1:0] b1_din;
    generate
        if (B1 == 1) begin : gen_b1_unity
            assign b1_din = din_sx1;
        end else begin : gen_b1_mult
            wire signed [2*W_EXT1-1:0] prod_b1 = din_sx1 * $signed(B1[W_EXT1-1:0]);
            assign b1_din = prod_b1[W_EXT1-1:0];
        end
    endgenerate

    wire signed [W_EXT1-1:0] w1_ext  = w1_sx + b1_din - a1_fb;

    wire sat1_hi = (w1_ext > I1_MAX);
    wire sat1_lo = (w1_ext < I1_MIN);

    wire signed [W_I1-1:0] w1_sat = sat1_hi ? I1_MAX[W_I1-1:0] :
                                    sat1_lo ? I1_MIN[W_I1-1:0] :
                                              w1_ext[W_I1-1:0];

    wire signed [W_I1-1:0] w1_nxt = (SAT != 0) ? w1_sat : w1_ext[W_I1-1:0];

    // Extensoes de sinal explicitas para o Integrador 2
    // w1 antes da atualizacao entra aqui (C1 = 1)
    wire signed [W_EXT2-1:0] w2_sx   = {{(W_EXT2-W_I2){w2[W_I2-1]}}, w2};
    wire signed [W_EXT2-1:0] w1_sx2  = {{(W_EXT2-W_I1){w1[W_I1-1]}}, w1};
    wire signed [W_EXT2-1:0] c1_w1;
    generate
        if (C1 == 1) begin : gen_c1_unity
            assign c1_w1 = w1_sx2;
        end else begin : gen_c1_mult
            wire signed [2*W_EXT2-1:0] prod_c1 = w1_sx2 * $signed(C1[W_EXT2-1:0]);
            assign c1_w1 = prod_c1[W_EXT2-1:0];
        end
    endgenerate

    // Soma estendida do Integrador 2: w2 + C1*w1 - A2*fb
    wire signed [W_EXT2-1:0] w2_ext  = w2_sx + c1_w1 - a2_fb;

    wire sat2_hi = (w2_ext > I2_MAX);
    wire sat2_lo = (w2_ext < I2_MIN);

    wire signed [W_I2-1:0] w2_sat = sat2_hi ? I2_MAX[W_I2-1:0] :
                                    sat2_lo ? I2_MIN[W_I2-1:0] :
                                              w2_ext[W_I2-1:0];

    wire signed [W_I2-1:0] w2_nxt = (SAT != 0) ? w2_sat : w2_ext[W_I2-1:0];

    // Registradores e quantizador de 1 bit
    always @(posedge clk) begin
        if (!rst_n) begin
            w1    <= {W_I1{1'b0}};
            w2    <= {W_I2{1'b0}};
            y_r   <= 1'b0;
            ovf_r <= 1'b0;
        end else if (en) begin
            w1    <= w1_nxt;
            w2    <= w2_nxt;
            // Quantizador de 1 bit: (w2_nxt >= 0)
            // Em complemento de dois: w2_nxt >= 0 <==> bit de sinal == 0
            y_r   <= ~w2_nxt[W_I2-1];
            ovf_r <= (SAT != 0) ? (sat1_hi | sat1_lo | sat2_hi | sat2_lo) : 1'b0;
        end
    end

    assign dout = y_r;
    assign ovf  = ovf_r;

endmodule
