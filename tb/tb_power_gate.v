`timescale 1ns/1ps
`default_nettype wire

// ---------------------------------------------------------------------------
// tb_power_gate.v — Simulacao gate-level pos-sintese Sky130 HD para extracao
//                   de atividade de chaveamento (VCD -> SAIF -> OpenSTA).
//
// Macros de selecao de DUT (compilar uma por vez):
//   -DDUT_DDSM1 | -DDUT_DDSM2 | -DDUT_EF2 | -DDUT_MASH111
//
// Plusargs:
//   +MODE=vec|dc        (padrao: vec)
//   +VEC=<arquivo>      (arquivo de vetores oficiais de sim/)
//   +DC=<valor_int>     (codigo DC inteiro com sinal, ex: 0 ou 29491)
//   +N=<amostras>       (padrao: 65536 para modo dc)
//   +VCD=<arquivo.vcd>  (caminho do VCD de saida)
// ---------------------------------------------------------------------------

module tb_power_gate;

    reg                 clk   = 1'b0;
    reg                 rst_n = 1'b0;
    reg                 en    = 1'b1;
    reg  signed [15:0]  din   = 16'sd0;

`ifdef DUT_MASH111
    wire signed [3:0]   dout_mash;
    wire                dout1, dout2, dout3, ovf;
    wire signed [31:0]  dout_mash_sx = {{28{dout_mash[3]}}, dout_mash};

    ddsm_mash111 dut (
        .clk(clk), .rst_n(rst_n), .en(en),
        .din(din), .dout_mash(dout_mash),
        .dout1(dout1), .dout2(dout2), .dout3(dout3),
        .ovf(ovf)
    );
`elsif DUT_DDSM2
    wire dout, ovf;
    ddsm2 dut (
        .clk(clk), .rst_n(rst_n), .en(en),
        .din(din), .dout(dout), .ovf(ovf)
    );
`elsif DUT_EF2
    wire dout, ovf;
    ddsm_ef2 dut (
        .clk(clk), .rst_n(rst_n), .en(en),
        .din(din), .dout(dout), .ovf(ovf)
    );
`else
    wire dout, ovf;
    ddsm1 dut (
        .clk(clk), .rst_n(rst_n), .en(en),
        .din(din), .dout(dout), .ovf(ovf)
    );
`endif

    // Clock de 100 MHz (periodo = 10 ns)
    always #5 clk = ~clk;

    reg [8*256-1:0]  mode_str;
    reg [8*256-1:0]  vec_path;
    reg [8*256-1:0]  vcd_path;
    reg [8*1024-1:0] linha;
    integer fd, r, u, yref;
    integer dc_val = 0;
    integer n_dc   = 65536;
    integer n      = 0;
    integer erros  = 0;
    integer n_ovf  = 0;
    integer t_start_active = 0;
    integer t_end_active   = 0;

    initial begin
        if (!$value$plusargs("MODE=%s", mode_str)) mode_str = "vec";
        if (!$value$plusargs("VEC=%s",  vec_path)) vec_path = "sim/vetores_ddsm1.txt";
        if (!$value$plusargs("VCD=%s",  vcd_path)) vcd_path = "sim/power/out.vcd";
        r = $value$plusargs("DC=%d", dc_val);
        r = $value$plusargs("N=%d",  n_dc);

        $dumpfile(vcd_path);
        $dumpvars(2, dut);

        // Reset sincrono (3 bordas de subida com rst_n=0)
        repeat (3) @(posedge clk);
        @(negedge clk) begin
            rst_n = 1'b1;
            t_start_active = $time;
        end

        if (mode_str == "dc") begin
            din = dc_val[15:0];
            for (n = 0; n < n_dc; n = n + 1) begin
                @(posedge clk);
                #1;
                if (ovf) n_ovf = n_ovf + 1;
            end
            @(negedge clk);
            t_end_active = $time;
            $display("POWER_GATE MODE=dc DC=%0d N=%0d OVF=%0d T_START=%0d T_END=%0d",
                     dc_val, n, n_ovf, t_start_active, t_end_active);
        end else begin
            fd = $fopen(vec_path, "r");
            if (fd == 0) begin
                $display("ERRO: nao abriu %0s", vec_path);
                $finish;
            end
            // Pula linha de cabecalho (# ...)
            r = $fgets(linha, fd);
            while ($fscanf(fd, "%d %d\n", u, yref) == 2) begin
                din = u[15:0];
                @(posedge clk);
                #1;
`ifdef DUT_MASH111
                if (dout_mash_sx !== yref) begin
                    erros = erros + 1;
                    if (erros <= 5)
                        $display("ERRO MASH i=%0d u=%0d esp=%0d obt=%0d", n, u, yref, dout_mash_sx);
                end
`else
                if (dout !== yref[0]) begin
                    erros = erros + 1;
                    if (erros <= 5)
                        $display("ERRO i=%0d u=%0d esp=%0d obt=%b", n, u, yref, dout);
                end
`endif
                if (ovf) n_ovf = n_ovf + 1;
                n = n + 1;
            end
            $fclose(fd);
            @(negedge clk);
            t_end_active = $time;
            $display("POWER_GATE MODE=vec VEC=%0s N=%0d ERROS=%0d OVF=%0d T_START=%0d T_END=%0d",
                     vec_path, n, erros, n_ovf, t_start_active, t_end_active);
        end

        $finish;
    end

endmodule
