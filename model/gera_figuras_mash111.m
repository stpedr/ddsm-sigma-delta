% gera_figuras_mash111.m — Gera gráficos comparativos 1a vs 2a vs 3a ordem (MASH 1-1-1)
clear; clc;

addpath('.');
p1 = le_params();
p2 = le_params('ddsm2');
p3 = le_params('ddsm_mash111');

W_IN = p1.W_IN;
FS = 2^(W_IN - 1);
ACC_MAX1 = 2^(p1.W_IN + p1.GUARD - 1) - 1;
ACC_MIN1 = -2^(p1.W_IN + p1.GUARD - 1);

N = 65536;
A = 0.50;
K = 41;
n = 0:N-1;
u     = max(min(round(A * FS * sin(2 * pi * K * n / N)), FS-1), -FS);
u_flt = A * FS * sin(2 * pi * K * n / N);

% Simulação dos três moduladores
[y1, ~, ~] = ddsm1(u, FS, ACC_MIN1, ACC_MAX1);
s1 = 2*y1 - 1;

[y2, ~, ~] = ddsm2(u, p2);
s2 = 2*y2 - 1;

[s3_dcl, ~, ~, ~, ~] = ddsm_mash111(u,     FS, ACC_MIN1, ACC_MAX1);
[s3_flt, ~, ~, ~, ~] = ddsm_mash111(u_flt, FS, ACC_MIN1, ACC_MAX1);

% 1. SQNR vs OSR
osrs = [16, 32, 64, 128, 256, 512];
sqnr_in = zeros(size(osrs));
sqnr1   = zeros(size(osrs));
sqnr2   = zeros(size(osrs));
sqnr3   = zeros(size(osrs));
sqnr3_f = zeros(size(osrs));

for i = 1:numel(osrs)
    sqnr_in(i) = snr_banda(u / FS, N, K, osrs(i));
    sqnr1(i)   = snr_banda(s1,     N, K, osrs(i));
    sqnr2(i)   = snr_banda(s2,     N, K, osrs(i));
    sqnr3(i)   = snr_banda(s3_dcl, N, K, osrs(i));
    sqnr3_f(i) = snr_banda(s3_flt, N, K, osrs(i));
end

dir_figs = fullfile(fileparts(mfilename('fullpath')), '..', 'figs');

% --- FIGURA 18: SQNR x OSR (1a vs 2a vs 3a ordem + Input 16b) ---
h18 = figure('visible', 'off');
semilogx(osrs, sqnr_in, 'g-.v', 'LineWidth', 1.5, 'MarkerSize', 6, 'Color', [0.1 0.6 0.2]); hold on;
semilogx(osrs, sqnr1,   'b-o',  'LineWidth', 1.5, 'MarkerSize', 6);
semilogx(osrs, sqnr2,   'r-s',  'LineWidth', 1.5, 'MarkerSize', 6);
semilogx(osrs, sqnr3,   'k-^',  'LineWidth', 1.5, 'MarkerSize', 6);
semilogx(osrs, sqnr3_f, 'k:^',  'LineWidth', 1.4, 'MarkerSize', 5);
grid on;
set(gca, 'XTick', osrs, 'XTickLabel', {'16', '32', '64', '128', '256', '512'});
xlim([14 600]);
ylim([20 175]);
xlabel('OSR (OverSampling Ratio)');
ylabel('SQNR na banda util (dB)');
title('Comparativo de SQNR x OSR: 1a vs 2a vs 3a Ordem (MASH 1-1-1) e Piso 16b');
legend({'Input 16b (piso da entrada, 3.0 dB/oit)', ...
        '1a Ordem (ddsm1, NTF 8.8 dB/oit)', ...
        '2a Ordem (ddsm2 CIFB, NTF 15.0 dB/oit)', ...
        '3a Ordem MASH (Entrada 16b)', ...
        '3a Ordem MASH (Entrada Float, NTF 21.1 dB/oit)'}, 'Location', 'NorthWest');
print(h18, fullfile(dir_figs, 'fig18_sqnr_ordem1x2x3.png'), '-dpng', '-r150');
close(h18);
fprintf('Figura 18 gerada com sucesso!\n');

% --- FIGURA 19: PSD Comparativa (20, 40 e 60 dB/dec) ---
w = (0.35875 - 0.48829*cos(2*pi*n/N) + 0.14128*cos(4*pi*n/N) - 0.01168*cos(6*pi*n/N));
W2 = sum(w.^2);

P1 = abs(fft(s1 .* w)).^2 / (N * W2);
P2 = abs(fft(s2 .* w)).^2 / (N * W2);
P3 = abs(fft(s3_dcl .* w)).^2 / (N * W2);

% Janelamento de Welch / Suavização em faixas de oitava para visualização limpa
f_norm = (0:N/2) / N;
P1_half = P1(1:N/2+1);
P2_half = P2(1:N/2+1);
P3_half = P3(1:N/2+1);

h19 = figure('visible', 'off');
semilogx(f_norm(2:end), 10*log10(P1_half(2:end)), 'Color', [0.6 0.6 1.0], 'LineWidth', 0.5); hold on;
semilogx(f_norm(2:end), 10*log10(P2_half(2:end)), 'Color', [1.0 0.6 0.6], 'LineWidth', 0.5);
semilogx(f_norm(2:end), 10*log10(P3_half(2:end)), 'Color', [0.4 0.4 0.4], 'LineWidth', 0.5);

% Linhas médias suavizadas
w_sm = 64;
p1_sm = filter(ones(1, w_sm)/w_sm, 1, 10*log10(P1_half(2:end)));
p2_sm = filter(ones(1, w_sm)/w_sm, 1, 10*log10(P2_half(2:end)));
p3_sm = filter(ones(1, w_sm)/w_sm, 1, 10*log10(P3_half(2:end)));

semilogx(f_norm(w_sm+1:end), p1_sm(w_sm:end), 'b-', 'LineWidth', 2.0);
semilogx(f_norm(w_sm+1:end), p2_sm(w_sm:end), 'r-', 'LineWidth', 2.0);
semilogx(f_norm(w_sm+1:end), p3_sm(w_sm:end), 'k-', 'LineWidth', 2.0);

grid on;
xlim([1e-4 0.5]);
ylim([-160 10]);
xlabel('Frequencia Normalizada (f / fs)');
ylabel('Densidade Espectral de Potencia (dB/bin)');
title('Comparativo de PSD: 20 dB/dec vs 40 dB/dec vs 60 dB/dec (MASH 1-1-1)');
legend({'1a ordem raw', '2a ordem raw', '3a ordem raw', ...
        '1a Ordem (20 dB/dec)', '2a Ordem (40 dB/dec)', '3a Ordem MASH (60 dB/dec)'}, ...
        'Location', 'NorthWest');
print(h19, fullfile(dir_figs, 'fig19_psd_ordem1x2x3.png'), '-dpng', '-r150');
close(h19);
fprintf('Figura 19 gerada com sucesso!\n');
