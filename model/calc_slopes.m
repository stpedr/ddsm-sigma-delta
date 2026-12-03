% calc_slopes.m — Calculo das inclinacoes exatas das 4 arquiteturas (OSR 16 a 512)
% Utiliza janela Blackman-Harris de 4 termos periodica (DFT-even, -92 dB sidelobes)
% em model/snr_banda.m.
clear; clc;
p1  = le_params();
p2  = le_params('ddsm2');
pef = le_params('ddsm_ef2');
p3  = le_params('ddsm_mash111');

FS = 2^(p1.W_IN - 1);
ACC_MAX1 = 2^(p1.W_IN + p1.GUARD - 1) - 1;
ACC_MIN1 = -2^(p1.W_IN + p1.GUARD - 1);

N = 65536;
A = 0.50;
K = 41;
n = 0:N-1;
x_ideal = A * sin(2 * pi * K * n / N);
u       = max(min(round(A * FS * sin(2 * pi * K * n / N)), FS-1), -FS);
u_flt   = x_ideal * FS;

[y1, ~, ~]     = ddsm1(u,     FS, ACC_MIN1, ACC_MAX1); s1     = 2*y1 - 1;
[y1_flt, ~, ~] = ddsm1(u_flt, FS, ACC_MIN1, ACC_MAX1); s1_flt = 2*y1_flt - 1;

[y2, ~, ~]     = ddsm2(u,     p2); s2     = 2*y2 - 1;
[y2_flt, ~, ~] = ddsm2(u_flt, p2); s2_flt = 2*y2_flt - 1;

[yef, ~, ~, ~]     = ddsm_ef2(u,     pef); sef     = 2*yef - 1;
[yef_flt, ~, ~, ~] = ddsm_ef2(u_flt, pef); sef_flt = 2*yef_flt - 1;

[s3_dcl, ~, ~, ~, ~] = ddsm_mash111(u,     FS, ACC_MIN1, ACC_MAX1);
[s3_flt, ~, ~, ~, ~] = ddsm_mash111(u_flt, FS, ACC_MIN1, ACC_MAX1);

osrs = [16, 32, 64, 128, 256, 512];
sqnr_piso  = zeros(size(osrs));
sqnr_in16b = zeros(size(osrs));
sqnr1      = zeros(size(osrs));
sqnr1_flt  = zeros(size(osrs));
sqnr2      = zeros(size(osrs));
sqnr2_flt  = zeros(size(osrs));
sqnref     = zeros(size(osrs));
sqnref_flt = zeros(size(osrs));
sqnr3      = zeros(size(osrs));
sqnr3_flt  = zeros(size(osrs));

for i = 1:numel(osrs)
    sqnr_piso(i)  = snr_banda(x_ideal, N, K, osrs(i));
    sqnr_in16b(i) = snr_banda(u / FS,  N, K, osrs(i));
    sqnr1(i)      = snr_banda(s1,      N, K, osrs(i));
    sqnr1_flt(i)  = snr_banda(s1_flt,  N, K, osrs(i));
    sqnr2(i)      = snr_banda(s2,      N, K, osrs(i));
    sqnr2_flt(i)  = snr_banda(s2_flt,  N, K, osrs(i));
    sqnref(i)     = snr_banda(sef,     N, K, osrs(i));
    sqnref_flt(i) = snr_banda(sef_flt, N, K, osrs(i));
    sqnr3(i)      = snr_banda(s3_dcl,  N, K, osrs(i));
    sqnr3_flt(i)  = snr_banda(s3_flt,  N, K, osrs(i));
end

fprintf('\n=== SQNR COM JANELA BLACKMAN-HARRIS 4-TERMOS (A=0.50, N=65536, K=41) ===\n');
fprintf('OSR:              16      32      64     128     256     512  | Slope [16..512] | Slope [16..64]\n');
fprintf('Piso Flt:      %6.2f  %6.2f  %6.2f  %6.2f  %6.2f  %6.2f\n', sqnr_piso);
c_in = polyfit(log2(osrs), sqnr_in16b, 1);
c_in64 = polyfit(log2(osrs(1:3)), sqnr_in16b(1:3), 1);
fprintf('Input 16b:     %6.2f  %6.2f  %6.2f  %6.2f  %6.2f  %6.2f  |     %5.2f       |     %5.2f\n', sqnr_in16b, c_in(1), c_in64(1));

rows = {
    'ddsm1 (16b)', sqnr1;
    'ddsm1 (Flt)', sqnr1_flt;
    'CIFB  (16b)', sqnr2;
    'CIFB  (Flt)', sqnr2_flt;
    'EF2   (16b)', sqnref;
    'EF2   (Flt)', sqnref_flt;
    'MASH  (16b)', sqnr3;
    'MASH  (Flt)', sqnr3_flt;
};

for r = 1:size(rows, 1)
    lbl = rows{r, 1};
    v   = rows{r, 2};
    c512 = polyfit(log2(osrs(1:6)), v(1:6), 1);
    c64  = polyfit(log2(osrs(1:3)), v(1:3), 1);
    fprintf('%-12s:  %6.2f  %6.2f  %6.2f  %6.2f  %6.2f  %6.2f  |     %5.2f       |     %5.2f\n', lbl, v, c512(1), c64(1));
end

c1_32_512 = polyfit(log2(osrs(2:6)), sqnr1_flt(2:6), 1);
fprintf('\nddsm1 (Flt) slope [32..512]: %.2f dB/oit\n', c1_32_512(1));
c1_64_512 = polyfit(log2(osrs(3:6)), sqnr1_flt(3:6), 1);
fprintf('ddsm1 (Flt) slope [64..512]: %.2f dB/oit\n', c1_64_512(1));

fprintf('\n=== TABELA W_IN RECOMENDADO (M_dB = 10 dB -> perda <= 0.41 dB) ===\n');
M_dB = 10;
osr_tab = [64, 128, 256];
for L = [1, 2, 3]
    fprintf('Ordem L=%d:\n', L);
    for o = osr_tab
        idx_o = find(osrs == o);
        w_teo_exact = L * log2(o / pi) + 0.5 * log2(2*L + 1) + M_dB / (20*log10(2));
        if L == 1, s_flt = sqnr1_flt(idx_o);
        elseif L == 2, s_flt = sqnr2_flt(idx_o);
        else, s_flt = sqnr3_flt(idx_o);
        end
        w_sim_exact = (s_flt - 1.7609 - 20*log10(A) - 10*log10(o) + M_dB) / (20*log10(2));
        fprintf('  OSR=%3d: W_teo=%.2f (ceil=%2d) | W_sim=%.2f (ceil=%2d) | SQNR_flt=%.2f dB\n', ...
            o, w_teo_exact, ceil(w_teo_exact), w_sim_exact, ceil(w_sim_exact), s_flt);
    end
end

fprintf('\n=== VERIFICACAO DDSM2_FIXO & DDSM2_SATUR COM BLACKMAN-HARRIS ===\n');
yf2 = ddsm2_flut(x_ideal);
fprintf('ddsm2_flut (A=0.5, OSR=64): %.2f dB\n', snr_banda(2*yf2 - 1, N, K, 64));
fprintf('ddsm2_fixo (A=0.5, OSR=64): %.4f dB\n', snr_banda(s2, N, K, 64));
u_090 = max(min(round(0.90 * FS * sin(2*pi*K*n/N)), FS-1), -FS);
[y2_090, ~, ~] = ddsm2(u_090, p2);
fprintf('ddsm2_fixo (A=0.9, OSR=64): %.4f dB\n', snr_banda(2*y2_090 - 1, N, K, 64));
for a_est = [0.10, 0.30, 0.50, 0.70, 0.80, 0.90, 0.95, 0.98, 1.00]
    u_e = max(min(round(a_est * FS * sin(2*pi*K*n/N)), FS-1), -FS);
    P_nl = p2; P_nl.W_I1 = 32; P_nl.W_I2 = 32; P_nl.SAT = 0;
    [ye, ~, ~] = ddsm2(u_e, P_nl);
    fprintf('  estab A=%.2f: SNR = %.2f dB\n', a_est, snr_banda(2*ye - 1, N, K, 64));
end
