// ---------------------------------------------------------------------------
// tb_ddsm_mash111.v — Comparacao bit a bit entre RTL e golden model (MASH 1-1-1)
//
// Le diretamente o arquivo de vetores gravado pelo golden model:
//   # W_IN=16 W_ACC=18 W_OUT=4 N=65536 ...
//   <entrada decimal com sinal> <saida esperada DCL decimal com sinal>
//
// O arquivo e escolhido com +VEC=<arquivo>; sem o argumento, usa
// vetores_mash111.txt (senoide A=0,50, OSR=64, K=41).
// O testbench RECUSA vetores cujo cabecalho nao bata com rtl/ddsm_mash111_params.vh.
// ---------------------------------------------------------------------------

`timescale 1ns/1ps

`include "ddsm_mash111_params.vh"

module tb_ddsm_mash111;

    localparam integer W_IN  = `DDSM_MASH111_W_IN;
    localparam integer W_ACC = `DDSM_MASH111_W_ACC;
    localparam integer W_OUT = `DDSM_MASH111_W_OUT;

    reg                    clk = 1'b0;
    reg                    rst_n = 1'b0;
    reg                    en = 1'b1;
    reg signed [W_IN-1:0]  din = {W_IN{1'b0}};
    wire signed [W_OUT-1:0] dout_mash;
    wire                   dout1, dout2, dout3, ovf;

    reg [8*256-1:0]  arq;
    reg [8*1024-1:0] linha;
    integer fd, r, h_win, h_wacc, h_wout;
    integer u, yref;

    integer n        = 0;
    integer erros    = 0;
    integer n_ovf    = 0;
    integer primeiro = -1;

    ddsm_mash111 #(
        .W_IN(W_IN),
        .GUARD(`DDSM_MASH111_GUARD),
        .W_OUT(W_OUT)
    ) dut (
        .clk(clk), .rst_n(rst_n), .en(en),
        .din(din), .dout_mash(dout_mash),
        .dout1(dout1), .dout2(dout2), .dout3(dout3),
        .ovf(ovf)
    );

    always #5 clk = ~clk;

    // Extensao de sinal explicita para 32 bits para comparacao estrita com yref
    wire signed [31:0] dout_mash_sx = {{(32-W_OUT){dout_mash[W_OUT-1]}}, dout_mash};

    initial begin
        if (!$value$plusargs("VEC=%s", arq)) arq = "vetores_mash111.txt";

        fd = $fopen(arq, "r");
        if (fd == 0) begin
            $display("ERRO: nao consegui abrir %0s", arq);
            $display(">>> FALHOU <<<");
            $finish;
        end

        // Cabecalho: confere se bate com rtl/ddsm_mash111_params.vh
        r = $fgets(linha, fd);
        r = $sscanf(linha, "# W_IN=%d W_ACC=%d W_OUT=%d", h_win, h_wacc, h_wout);
        if (r != 3 || h_win != W_IN || h_wacc != W_ACC || h_wout != W_OUT) begin
            $display("ERRO: %0s cabecalho W_IN=%0d W_ACC=%0d W_OUT=%0d, mas RTL usa W_IN=%0d W_ACC=%0d W_OUT=%0d",
                     arq, h_win, h_wacc, h_wout, W_IN, W_ACC, W_OUT);
            $display(">>> FALHOU <<<");
            $finish;
        end

        // Reset sincrono
        repeat (3) @(posedge clk);
        @(negedge clk) rst_n = 1'b1;

        while ($fscanf(fd, "%d %d\n", u, yref) == 2) begin
            din = u[W_IN-1:0];
            @(posedge clk);
            #1; // deixa os registradores assentarem

            if (dout_mash_sx !== yref) begin
                erros = erros + 1;
                if (primeiro < 0) primeiro = n;
                if (erros <= 10)
                    $display("ERRO  i=%0d  din=%0d  esperado=%0d  obtido=%0d",
                             n, u, yref, dout_mash_sx);
            end

            if (ovf) n_ovf = n_ovf + 1;
            n = n + 1;
        end
        $fclose(fd);

        $display("");
        $display("--- resultado: %0s ---", arq);
        $display("amostras comparadas : %0d", n);
        $display("divergencias        : %0d", erros);
        if (erros > 0)
            $display("primeira divergencia: i = %0d", primeiro);
        $display("ciclos com overflow : %0d", n_ovf);
        $display("");
        if (n > 0 && erros == 0)
            $display(">>> RTL BATE COM O GOLDEN MODEL <<<");
        else
            $display(">>> FALHOU <<<");

        $finish;
    end

endmodule
