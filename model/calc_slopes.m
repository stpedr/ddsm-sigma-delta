% Script para calcular as inclinacoes exatas sob todas as faixas de OSR
clear; clc;
p1 = le_params();
p2 = le_params('ddsm2');
pef = le_params('ddsm_ef2');
p3 = le_params('ddsm_mash111');

FS = 2^(p1.W_IN - 1);
ACC_MAX1 = 2^(p1.W_IN + p1.GUARD - 1) - 1;
ACC_MIN1 = -2^(p1.W_IN + p1.GUARD - 1);

N = 65536;
A = 0.50;
K = 41;
n = 0:N-1;
u = max(min(round(A * FS * sin(2 * pi * K * n / N)), FS-1), -FS);

[y1, ~, ~] = ddsm1(u, FS, ACC_MIN1, ACC_MAX1);
s1 = 2*y1 - 1;

[y2, ~, ~] = ddsm2(u, p2);
s2 = 2*y2 - 1;

[yef, ~, ~, ~] = ddsm_ef2(u, pef);
sef = 2*yef - 1;

[s3_dcl, ~, ~, ~, ~] = ddsm_mash111(u, FS, ACC_MIN1, ACC_MAX1);

osrs = [16, 32, 64, 128, 256];
sqnr1 = zeros(size(osrs));
sqnr2 = zeros(size(osrs));
sqnref = zeros(size(osrs));
sqnr3 = zeros(size(osrs));

for i = 1:numel(osrs)
    sqnr1(i)  = snr_banda(s1, N, K, osrs(i));
    sqnr2(i)  = snr_banda(s2, N, K, osrs(i));
    sqnref(i) = snr_banda(sef, N, K, osrs(i));
    sqnr3(i)  = snr_banda(s3_dcl, N, K, osrs(i));
end

fprintf('\n=== SQNR TABLE (A=0.50, N=65536, K=41) ===\n');
fprintf('OSR:     16      32      64     128     256\n');
fprintf('ddsm1:  %6.2f  %6.2f  %6.2f  %6.2f  %6.2f\n', sqnr1);
fprintf('CIFB:   %6.2f  %6.2f  %6.2f  %6.2f  %6.2f\n', sqnr2);
fprintf('EF2:    %6.2f  %6.2f  %6.2f  %6.2f  %6.2f\n', sqnref);
fprintf('MASH:   %6.2f  %6.2f  %6.2f  %6.2f  %6.2f\n', sqnr3);

ranges = { 'OSR [16, 32, 64, 128]', 1:4;
           'OSR [32, 64, 128]',      2:4;
           'OSR [32, 64, 128, 256]', 2:5;
           'OSR [16, 32, 64, 128, 256]', 1:5 };

for r = 1:size(ranges, 1)
    lbl = ranges{r, 1};
    idx = ranges{r, 2};
    p1 = polyfit(log2(osrs(idx)), sqnr1(idx), 1);
    p2 = polyfit(log2(osrs(idx)), sqnr2(idx), 1);
    pef = polyfit(log2(osrs(idx)), sqnref(idx), 1);
    p3 = polyfit(log2(osrs(idx)), sqnr3(idx), 1);
    fprintf('\n=== Slopes %s ===\n', lbl);
    fprintf('ddsm1 (1a): %5.2f dB/oit (teo:  9.00)\n', p1(1));
    fprintf('CIFB  (2a): %5.2f dB/oit (teo: 15.00)\n', p2(1));
    fprintf('EF2   (2a): %5.2f dB/oit (teo: 15.00)\n', pef(1));
    fprintf('MASH  (3a): %5.2f dB/oit (teo: 21.07)\n', p3(1));
end
