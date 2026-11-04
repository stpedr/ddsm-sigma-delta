// ---------------------------------------------------------------------------
// ddsm_mash111.v — Modulador delta-sigma digital MASH 1-1-1 de 3a ordem
//
// Arquitetura:
//   Cascata pipelinada de tres estagios de 1a ordem com Digital Cancellation
//   Logic (DCL). Cada estagio utiliza um acumulador de W_ACC = 18 bits,
//   exatamente como no modulador de 1a ordem ddsm1.v.
//
//   STF(z) = z^-3
//   NTF(z) = (1 - z^-1)^3 (declive de 60 dB/dec, 21.07 dB/oitava de SQNR)
//
//   Estabilidade incondicional em toda a faixa de entrada [-FS, +FS-1].
//   Excursao maxima de todos os acumuladores comprovadamente <= 2.0*FS.
//
// Entradas / Saidas:
//   din       : palavra de 16 bits com sinal ([-32768, +32767])
//   dout_mash : saida DCL multi-nivel de 4 bits com sinal (niveis impares em [-7, +7])
//   dout1/2/3 : saidas individuais de 1 bit {0,1} de cada estagio
//   ovf       : pulso se qualquer acumulador atingir os limites de saturacao
// ---------------------------------------------------------------------------

`include "ddsm_mash111_params.vh"

module ddsm_mash111 #(
    parameter integer W_IN  = `DDSM_MASH111_W_IN,
    parameter integer GUARD = `DDSM_MASH111_GUARD,
    parameter integer W_OUT = `DDSM_MASH111_W_OUT
)(
    input  wire                    clk,
    input  wire                    rst_n,      // reset sincrono, ativo baixo
    input  wire                    en,         // habilita uma amostra por ciclo
    input  wire signed [W_IN-1:0]  din,
    output wire signed [W_OUT-1:0] dout_mash,  // saida multi-nivel DCL [-7, +7]
    output wire                    dout1,      // bitstream 1-bit estagio 1
    output wire                    dout2,      // bitstream 1-bit estagio 2
    output wire                    dout3,      // bitstream 1-bit estagio 3
    output wire                    ovf         // alarme de saturacao preventiva
);

    localparam integer W_ACC = W_IN + GUARD;
    localparam integer W_EXT = W_ACC + 2; // folga para somas intermediarias

    localparam signed [W_EXT-1:0] FS      =  2**(W_IN-1);            // +32768
    localparam signed [W_EXT-1:0] ACC_MAX =  2**(W_ACC-1) - 1;       // +131071
    localparam signed [W_EXT-1:0] ACC_MIN = -(2**(W_ACC-1));         // -131072

    // =======================================================================
    // REGISTRADORES DOS ESTÁGIOS
    // =======================================================================
    reg signed [W_ACC-1:0] acc1, acc2, acc3;
    reg                    y1_r, y2_r, y3_r;
    reg                    ovf_r;

    // Registradores de balanceamento da DCL (pipeline)
    reg signed [1:0] s1_d1, s1_d2;
    reg signed [1:0] s2_d1, s2_d2;
    reg signed [1:0] s3_d1, s3_d2;

    // Realimentacao individual de cada estagio (+/- FS)
    wire signed [W_EXT-1:0] fb1 = y1_r ? FS : -FS;
    wire signed [W_EXT-1:0] fb2 = y2_r ? FS : -FS;
    wire signed [W_EXT-1:0] fb3 = y3_r ? FS : -FS;

    // =======================================================================
    // ESTÁGIO 1 (idêntico ao ddsm1.v)
    // =======================================================================
    wire signed [W_EXT-1:0] acc1_sx = {{(W_EXT-W_ACC){acc1[W_ACC-1]}}, acc1};
    wire signed [W_EXT-1:0] din_sx  = {{(W_EXT-W_IN){din[W_IN-1]}},   din};
    wire signed [W_EXT-1:0] acc1_ext = acc1_sx + din_sx - fb1;

    wire sat_hi1 = (acc1_ext > ACC_MAX);
    wire sat_lo1 = (acc1_ext < ACC_MIN);
    wire signed [W_ACC-1:0] acc1_nxt = sat_hi1 ? ACC_MAX[W_ACC-1:0] :
                                       sat_lo1 ? ACC_MIN[W_ACC-1:0] :
                                                 acc1_ext[W_ACC-1:0];

    // =======================================================================
    // SINAIS INTER-ESTÁGIOS (saídas dos registradores do ciclo anterior)
    // u2 = -e1 = acc1 - fb1
    // u3 = -e2 = acc2 - fb2
    // =======================================================================
    wire signed [W_EXT-1:0] u2_ext = acc1_sx - fb1;
    wire signed [W_EXT-1:0] acc2_sx = {{(W_EXT-W_ACC){acc2[W_ACC-1]}}, acc2};
    wire signed [W_EXT-1:0] acc2_ext = acc2_sx + u2_ext - fb2;

    wire sat_hi2 = (acc2_ext > ACC_MAX);
    wire sat_lo2 = (acc2_ext < ACC_MIN);
    wire signed [W_ACC-1:0] acc2_nxt = sat_hi2 ? ACC_MAX[W_ACC-1:0] :
                                       sat_lo2 ? ACC_MIN[W_ACC-1:0] :
                                                 acc2_ext[W_ACC-1:0];

    wire signed [W_EXT-1:0] u3_ext = acc2_sx - fb2;
    wire signed [W_EXT-1:0] acc3_sx = {{(W_EXT-W_ACC){acc3[W_ACC-1]}}, acc3};
    wire signed [W_EXT-1:0] acc3_ext = acc3_sx + u3_ext - fb3;

    wire sat_hi3 = (acc3_ext > ACC_MAX);
    wire sat_lo3 = (acc3_ext < ACC_MIN);
    wire signed [W_ACC-1:0] acc3_nxt = sat_hi3 ? ACC_MAX[W_ACC-1:0] :
                                       sat_lo3 ? ACC_MIN[W_ACC-1:0] :
                                                 acc3_ext[W_ACC-1:0];

    // =======================================================================
    // ATUALIZAÇÃO SÍNCRONA
    // =======================================================================
    always @(posedge clk) begin
        if (!rst_n) begin
            acc1  <= {W_ACC{1'b0}};
            acc2  <= {W_ACC{1'b0}};
            acc3  <= {W_ACC{1'b0}};
            y1_r  <= 1'b0;
            y2_r  <= 1'b0;
            y3_r  <= 1'b0;
            ovf_r <= 1'b0;

            s1_d1 <= -2'sd1; s1_d2 <= -2'sd1;
            s2_d1 <= -2'sd1; s2_d2 <= -2'sd1;
            s3_d1 <= -2'sd1; s3_d2 <= -2'sd1;
        end else if (en) begin
            acc1  <= acc1_nxt;
            acc2  <= acc2_nxt;
            acc3  <= acc3_nxt;

            // Quantizadores de 1 bit (complemento do bit de sinal)
            y1_r  <= ~acc1_nxt[W_ACC-1];
            y2_r  <= ~acc2_nxt[W_ACC-1];
            y3_r  <= ~acc3_nxt[W_ACC-1];

            ovf_r <= sat_hi1 | sat_lo1 | sat_hi2 | sat_lo2 | sat_hi3 | sat_lo3;

            // Pipeline de alinhamento da DCL: converte {0,1} para {-1,+1}
            s1_d1 <= y1_r ? 2'sd1 : -2'sd1;
            s1_d2 <= s1_d1;

            s2_d1 <= y2_r ? 2'sd1 : -2'sd1;
            s2_d2 <= s2_d1;

            s3_d1 <= y3_r ? 2'sd1 : -2'sd1;
            s3_d2 <= s3_d1;
        end
    end

    // =======================================================================
    // DIGITAL CANCELLATION LOGIC (DCL)
    // S_DCL(z) = z^-2 * S1(z) + (z^-1 - z^-2) * S2(z) + (1 - 2*z^-1 + z^-2) * S3(z)
    // =======================================================================
    wire signed [1:0] s3_cur = y3_r ? 2'sd1 : -2'sd1;

    // Extensões de sinal para a soma de 4 bits
    wire signed [W_OUT-1:0] term1 = {{(W_OUT-2){s1_d2[1]}}, s1_d2};
    wire signed [W_OUT-1:0] term2 = {{(W_OUT-2){s2_d1[1]}}, s2_d1} - {{(W_OUT-2){s2_d2[1]}}, s2_d2};
    wire signed [W_OUT-1:0] term3 = {{(W_OUT-2){s3_cur[1]}}, s3_cur}
                                  - ({{(W_OUT-2){s3_d1[1]}}, s3_d1} <<< 1)
                                  + {{(W_OUT-2){s3_d2[1]}}, s3_d2};

    assign dout_mash = term1 + term2 + term3;
    assign dout1     = y1_r;
    assign dout2     = y2_r;
    assign dout3     = y3_r;
    assign ovf       = ovf_r;

endmodule
