%% gera_figura_slide.m
% Gera grafico comparativo de alto impacto para apresentacao rapida:
% Comparacao 1a Ordem vs 2a Ordem (Desempenho, Noise Shaping e Estabilidade).

clear; close all;

OSR = 64;
fB = 1 / (2 * OSR);
LW = 2.0; FSZ = 10;

f = figure('Color', 'w', 'Position', [50 50 1200 420]);

%% 1. Comparacao de Espectro / Noise Shaping (1a vs 2a Ordem)
subplot(1, 3, 1);
freq = logspace(-4, log10(0.5), 1000);
z = exp(-1j * 2 * pi * freq);
ntf1_mag = 20 * log10(abs(1 - z));
ntf2_mag = 20 * log10(abs((1 - z).^2));

h1 = semilogx(freq, ntf1_mag, 'LineWidth', LW, 'Color', [0.4 0.4 0.4]); hold on;
h2 = semilogx(freq, ntf2_mag, 'LineWidth', LW + 0.5, 'Color', [0.1 0.5 0.9]);
h3 = plot([fB fB], [-100 20], 'r--', 'LineWidth', 1.5);
text(0.0003, -80, 'Banda Util (OSR=64)', 'FontSize', FSZ-1, 'Color', [0.1 0.6 0.2]);

grid on; box on; set(gca, 'FontSize', FSZ);
xlim([1e-4 0.5]); ylim([-90 15]);
xlabel('Frequencia (f / fs)'); ylabel('Magnitude da NTF [dB]');
title('1. Filtragem de Ruido (Noise Shaping)');
legend([h1, h2, h3], {'1a Ordem (20 dB/dec)', '2a Ordem (40 dB/dec)', 'Borda da Banda'}, 'Location', 'northwest');

%% 2. Comparacao de Desempenho (SNR vs OSR)
subplot(1, 3, 2);
osr_vec = [32 64 128 256];
snr_ordem1 = [38.9, 46.6, 54.9, 64.9];
snr_ordem2 = [58.1, 71.3, 86.5, 101.0];

h4 = plot(log2(osr_vec), snr_ordem1, 's--', 'LineWidth', LW, 'MarkerSize', 8, 'Color', [0.4 0.4 0.4]); hold on;
h5 = plot(log2(osr_vec), snr_ordem2, 'o-', 'LineWidth', LW + 0.5, 'MarkerSize', 8, 'Color', [0.1 0.5 0.9]);

% Destacar ganho no OSR=64
plot([6 6], [46.6 71.3], 'g-', 'LineWidth', 2.5);
text(6.05, 59, '+24,7 dB (+4 bits)', 'FontSize', FSZ, 'Color', [0.1 0.6 0.2]);

grid on; box on; set(gca, 'FontSize', FSZ);
set(gca, 'XTick', log2(osr_vec), 'XTickLabel', {'32', '64', '128', '256'});
xlim([4.8 8.2]); ylim([30 110]);
xlabel('Sobreamostragem (OSR)'); ylabel('SNR na Banda [dB]');
title('2. Salto de Desempenho (SNR)');
legend([h4, h5], {'1a Ordem (9 dB/oitava)', '2a Ordem (15 dB/oitava)'}, 'Location', 'northwest');

%% 3. O Desafio de Estabilidade & Solucao
subplot(1, 3, 3);
A_vec = [0.1 0.3 0.5 0.7 0.8 0.9 0.95 0.98 1.0];
acc_ordem1 = 1 + A_vec;
w2_ordem2  = [2.85 3.18 4.07 5.88 7.73 10.85 15.54 40.10 131.71];

h6 = semilogy(A_vec, acc_ordem1, 's--', 'LineWidth', LW, 'MarkerSize', 7, 'Color', [0.4 0.4 0.4]); hold on;
h7 = semilogy(A_vec, w2_ordem2, 'o-', 'LineWidth', LW + 0.5, 'MarkerSize', 7, 'Color', [0.85 0.25 0.15]);
h8 = plot([0 1.0], [32 32], 'm-.', 'LineWidth', 1.5);
plot([0.9 0.9], [0.5 200], 'r--', 'LineWidth', 1.5);

text(0.40, 42, 'Teto Saturacao W_I2 = 21b (32 FS)', 'Color', [0.6 0 0.6], 'FontSize', FSZ-2);
text(0.70, 1.2, 'Faixa Segura |x| <= 0,90', 'Color', [0.8 0 0], 'FontSize', FSZ-2);

grid on; box on; set(gca, 'FontSize', FSZ);
xlim([0 1.02]); ylim([0.8 200]);
xlabel('Amplitude de Entrada (A)'); ylabel('Excursao Maxima / FS');
title('3. Estabilidade & Protecao');
legend([h6, h7, h8], {'1a Ordem (|acc| <= 2 FS)', '2a Ordem (w2 natural)', 'Saturacao (21 bits)'}, 'Location', 'northwest');

set(f, 'PaperUnits', 'inches', 'PaperPosition', [0 0 12 4.2]);
print(f, '-dpng', '-r150', fullfile(fileparts(mfilename('fullpath')), '..', 'figs', 'fig_slide_comparativo.png'));
fprintf('Figura gerada com sucesso em figs/fig_slide_comparativo.png\n');
