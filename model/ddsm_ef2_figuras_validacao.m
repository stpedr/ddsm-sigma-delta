% ddsm_ef2_figuras_validacao.m — Caracterização e Comparativo Completo:
% EF2 (Error-Feedback 2a ordem) vs CIFB (ddsm2) vs 1a ordem (ddsm1) vs MASH 1-1-1
%
% Gera:
%   Fig 20: SQNR x OSR (1a vs CIFB2 vs EF2 vs MASH 1-1-1)
%   Fig 21: PSD Comparativa (EF2 vs CIFB2 com declive 40 dB/dec)
%   Fig 22: Panorama Comparativo das 4 Arquiteturas (SQNR x A, PSD banda, Área e Desaturação)

clear; close all; clc;

addpath('.');
p1  = le_params();
p2  = le_params('ddsm2');
pef = le_params('ddsm_ef2');
p3  = le_params('ddsm_mash111');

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

fprintf('=== SIMULANDO AS 4 ARQUITETURAS (N=%d, A=%.2f, K=%d) ===\n', N, A, K);

% 1. ddsm1 (1a ordem)
[y1, ~, ~] = ddsm1(u, FS, ACC_MIN1, ACC_MAX1);
s1 = 2*y1 - 1;

% 2. ddsm2 (2a ordem CIFB)
[y2, ~, ~] = ddsm2(u, p2);
s2 = 2*y2 - 1;

% 3. ddsm_ef2 (2a ordem Error-Feedback)
[yef, ~, ~, ~] = ddsm_ef2(u, pef);
sef = 2*yef - 1;

% 4. ddsm_mash111 (3a ordem MASH 1-1-1)
[s3_dcl, ~, ~, ~, ~] = ddsm_mash111(u,     FS, ACC_MIN1, ACC_MAX1);
[s3_flt, ~, ~, ~, ~] = ddsm_mash111(u_flt, FS, ACC_MIN1, ACC_MAX1);

% =========================================================================
% FIGURA 20: SQNR x OSR (1a vs CIFB2 vs EF2 vs MASH 1-1-1 + Input 16b)
% =========================================================================
osrs = [16, 32, 64, 128, 256, 512];
sqnr_in = zeros(size(osrs));
sqnr1   = zeros(size(osrs));
sqnr2   = zeros(size(osrs));
sqnref  = zeros(size(osrs));
sqnr3   = zeros(size(osrs));
sqnr3_f = zeros(size(osrs));

for i = 1:numel(osrs)
    sqnr_in(i) = snr_banda(u / FS, N, K, osrs(i));
    sqnr1(i)   = snr_banda(s1,     N, K, osrs(i));
    sqnr2(i)   = snr_banda(s2,     N, K, osrs(i));
    sqnref(i)  = snr_banda(sef,    N, K, osrs(i));
    sqnr3(i)   = snr_banda(s3_dcl, N, K, osrs(i));
    sqnr3_f(i) = snr_banda(s3_flt, N, K, osrs(i));
end

fprintf('\n--- RESULTADOS SQNR (dB) @ OSR=64 ---\n');
fprintf('Input 16b (Piso)     : %6.2f dB\n', sqnr_in(3));
fprintf('1a Ordem (ddsm1)     : %6.2f dB (%.1f bits)\n', sqnr1(3), (sqnr1(3)-1.76)/6.02);
fprintf('2a Ordem (CIFB ddsm2): %6.2f dB (%.1f bits)\n', sqnr2(3), (sqnr2(3)-1.76)/6.02);
fprintf('2a Ordem (EF2)       : %6.2f dB (%.1f bits)\n', sqnref(3), (sqnref(3)-1.76)/6.02);
fprintf('3a Ordem (MASH 16b)  : %6.2f dB (%.1f bits)\n', sqnr3(3), (sqnr3(3)-1.76)/6.02);
fprintf('3a Ordem (MASH Flt)  : %6.2f dB (%.1f bits)\n', sqnr3_f(3), (sqnr3_f(3)-1.76)/6.02);

dir_figs = fullfile(fileparts(mfilename('fullpath')), '..', 'figs');
if ~exist(dir_figs, 'dir'), mkdir(dir_figs); end

h20 = figure('visible', 'off');
semilogx(osrs, sqnr_in, 'g-.v', 'LineWidth', 1.6, 'MarkerSize', 6, 'Color', [0.1 0.6 0.2]); hold on;
semilogx(osrs, sqnr1,   'b-o',  'LineWidth', 1.6, 'MarkerSize', 6);
semilogx(osrs, sqnr2,   'r--s', 'LineWidth', 1.6, 'MarkerSize', 6);
semilogx(osrs, sqnref,  'm-d',  'LineWidth', 1.6, 'MarkerSize', 6);
semilogx(osrs, sqnr3,   'k-^',  'LineWidth', 1.6, 'MarkerSize', 6);
semilogx(osrs, sqnr3_f, 'k:^',  'LineWidth', 1.4, 'MarkerSize', 5);
grid on;
set(gca, 'XTick', osrs, 'XTickLabel', {'16', '32', '64', '128', '256', '512'});
xlim([14 600]);
ylim([20 175]);
xlabel('OSR (OverSampling Ratio)');
ylabel('SQNR na banda util (dB)');
title('Comparativo de SQNR x OSR: 4 Arquiteturas e Piso de Entrada (16b)');
legend({'Input 16b (piso de entrada, 3.0 dB/oit)', ...
        '1a Ordem (ddsm1, NTF 8.8 dB/oit)', ...
        '2a Ordem CIFB (ddsm2, NTF 15.0 dB/oit)', ...
        '2a Ordem EF (ddsm\_ef2, NTF 15.1 dB/oit)', ...
        '3a Ordem MASH (Entrada 16b)', ...
        '3a Ordem MASH (Entrada Float, NTF 21.1 dB/oit)'}, 'Location', 'NorthWest');
print(h20, fullfile(dir_figs, 'fig20_sqnr_ef2_cifb2_mash111.png'), '-dpng', '-r150');
close(h20);
fprintf('Figura 20 gerada com sucesso!\n');

% =========================================================================
% FIGURA 21: PSD Comparativa (EF2 vs CIFB2)
% =========================================================================
w = 0.35875 - 0.48829*cos(2*pi*n/N) + 0.14128*cos(4*pi*n/N) - 0.01168*cos(6*pi*n/N);
W2 = sum(w.^2);

P2  = abs(fft(s2 .* w)).^2 / (N * W2);
Pef = abs(fft(sef .* w)).^2 / (N * W2);

f_norm = (0:N/2) / N;
P2_half  = P2(1:N/2+1);
Pef_half = Pef(1:N/2+1);

h21 = figure('visible', 'off');
semilogx(f_norm(2:end), 10*log10(P2_half(2:end)),  'Color', [1.0 0.7 0.7], 'LineWidth', 0.5); hold on;
semilogx(f_norm(2:end), 10*log10(Pef_half(2:end)), 'Color', [0.8 0.5 0.8], 'LineWidth', 0.5);

% Medias moveis
w_sm = 64;
p2_sm  = filter(ones(1, w_sm)/w_sm, 1, 10*log10(P2_half(2:end)));
pef_sm = filter(ones(1, w_sm)/w_sm, 1, 10*log10(Pef_half(2:end)));

semilogx(f_norm(w_sm+1:end), p2_sm(w_sm:end),  'r-', 'LineWidth', 2.0);
semilogx(f_norm(w_sm+1:end), pef_sm(w_sm:end), 'm--', 'LineWidth', 2.0);

% Reta teorica 40 dB/dec
f_ref = [1e-3, 1e-1];
y_ref = [-90, -10]; % 40 dB por decada
semilogx(f_ref, y_ref, 'k:', 'LineWidth', 1.8);

grid on;
xlim([1e-4 0.5]);
ylim([-150 10]);
xlabel('Frequencia Normalizada (f / fs)');
ylabel('Densidade Espectral de Potencia (dB/bin)');
title('Comparativo de PSD: CIFB (ddsm2) vs Error-Feedback (ddsm\_ef2)');
legend({'CIFB (ddsm2) raw', 'EF2 raw', ...
        'CIFB (ddsm2) suavizado', 'EF2 suavizado', ...
        'Referencia teorica 40 dB/dec'}, 'Location', 'NorthWest');
print(h21, fullfile(dir_figs, 'fig21_psd_ef2_vs_cifb2.png'), '-dpng', '-r150');
close(h21);
fprintf('Figura 21 gerada com sucesso!\n');

% =========================================================================
% FIGURA 22: Panorama Comparativo das 4 Arquiteturas
% =========================================================================
% Varredura de amplitude para CIFB2 e EF2
Amps = [0.05, 0.10, 0.20, 0.30, 0.40, 0.50, 0.60, 0.70, 0.75, 0.80, 0.85, 0.90, 0.95];
sqnr_a_cifb = zeros(size(Amps));
sqnr_a_ef2  = zeros(size(Amps));
sqnr_a_m3   = zeros(size(Amps));

for ia = 1:numel(Amps)
    a_val = Amps(ia);
    u_a = max(min(round(a_val * FS * sin(2 * pi * K * n / N)), FS-1), -FS);
    
    [y2_a, ~, ~] = ddsm2(u_a, p2);
    sqnr_a_cifb(ia) = snr_banda(2*y2_a - 1, N, K, 64);
    
    [yef_a, ~, ~, ~] = ddsm_ef2(u_a, pef);
    sqnr_a_ef2(ia) = snr_banda(2*yef_a - 1, N, K, 64);
    
    [sm3_a, ~, ~, ~, ~] = ddsm_mash111(u_a, FS, ACC_MIN1, ACC_MAX1);
    sqnr_a_m3(ia) = snr_banda(sm3_a, N, K, 64);
end

h22 = figure('visible', 'off', 'position', [100 100 1000 800]);

% Subplot 1: SQNR x Amplitude (OSR=64)
subplot(2, 2, 1);
plot(Amps, sqnr_a_cifb, 'r--s', 'LineWidth', 1.6, 'MarkerSize', 6); hold on;
plot(Amps, sqnr_a_ef2,  'm-d',  'LineWidth', 1.6, 'MarkerSize', 6);
plot(Amps, sqnr_a_m3,   'k-^',  'LineWidth', 1.6, 'MarkerSize', 6);
grid on;
xlabel('Amplitude Relativa (u / FS)');
ylabel('SQNR @ OSR=64 (dB)');
title('(a) SQNR x Amplitude de Entrada');
legend({'CIFB (ddsm2)', 'EF2', 'MASH 1-1-1'}, 'Location', 'SouthWest');

% Subplot 2: SQNR x OSR
subplot(2, 2, 2);
semilogx(osrs, sqnr_in, 'g-.v', 'LineWidth', 1.4, 'Color', [0.1 0.6 0.2]); hold on;
semilogx(osrs, sqnr1,   'b-o',  'LineWidth', 1.6);
semilogx(osrs, sqnr2,   'r--s', 'LineWidth', 1.6);
semilogx(osrs, sqnref,  'm-d',  'LineWidth', 1.6);
semilogx(osrs, sqnr3,   'k-^',  'LineWidth', 1.6);
semilogx(osrs, sqnr3_f, 'k:^',  'LineWidth', 1.4);
grid on;
set(gca, 'XTick', osrs, 'XTickLabel', {'16', '32', '64', '128', '256', '512'});
xlim([14 600]);
ylim([20 175]);
xlabel('OSR');
ylabel('SQNR (dB)');
title('(b) SQNR x OSR e Piso 16b');
legend({'Input 16b (+3 dB/oit)', '1a Ordem (8.8 dB/oit)', 'CIFB2 (15.0 dB/oit)', 'EF2 (15.1 dB/oit)', 'MASH 16b', 'MASH Flt (21.1 dB/oit)'}, 'Location', 'NorthWest');

% Subplot 3: Area de Silicio (Numero de Celulas Sky130 HD)
subplot(2, 2, 3);
celulas = [169, 385, 398, 660];
arqs = {'1a Ordem', 'EF2 (2a)', 'CIFB (2a)', 'MASH 1-1-1 (3a)'};
b = bar(celulas, 0.6);
set(b, 'FaceColor', [0.2 0.6 0.8]);
set(gca, 'XTickLabel', arqs);
ylabel('Celulas Padrao (Sky130 HD)');
title('(c) Complexidade de Hardware (Sky130 HD)');
grid on;
for ib = 1:4
    text(ib, celulas(ib) + 25, sprintf('%d', celulas(ib)), 'HorizontalAlignment', 'center', 'FontWeight', 'bold');
end
ylim([0 800]);

% Subplot 4: Latencia de Recuperacao de Saturacao (Ciclos)
subplot(2, 2, 4);
recup_ciclos = [0, 1, 25, 0]; % 1a ordem: nao satura; EF2: 1 ciclo; CIFB: 25 ciclos; MASH: incondicional
b2 = bar(recup_ciclos, 0.6);
set(b2, 'FaceColor', [0.85 0.35 0.25]);
set(gca, 'XTickLabel', arqs);
ylabel('Ciclos de Clock');
title('(d) Tempo de Recuperacao Pos-Sobrecarga');
grid on;
for ib = 1:4
    if recup_ciclos(ib) == 0
        text(ib, 2, 'Incondic.', 'HorizontalAlignment', 'center', 'FontWeight', 'bold');
    else
        text(ib, recup_ciclos(ib) + 1.5, sprintf('%d ciclos', recup_ciclos(ib)), 'HorizontalAlignment', 'center', 'FontWeight', 'bold');
    end
end
ylim([0 30]);

print(h22, fullfile(dir_figs, 'fig22_comparativo_quatro_arquiteturas.png'), '-dpng', '-r150');
close(h22);
fprintf('Figura 22 gerada com sucesso!\n');
