%% figura_platos_ddsm2.m
%  Gera as figuras comparativas de tons idle entre 1a e 2a ordem,
%  a partir de:
%    - figs/tons_idle_dc.mat        (1a ordem)
%    - figs/tons_idle_dc_ddsm2.mat  (2a ordem)
%
%  Fig. 15 — Panorama comparativo de ruido DC: 1a vs 2a Ordem (x in [0, 0.95])
%  Fig. 16 — Zooms dos tons idle na 2a ordem (ruido e frequencia do tom)
%  Fig. 17 — Comparacao direta dos platos em x = 0 e x = 1/2 (1a vs 2a Ordem)
%
%  Salva PNG (300 dpi) e PDF em figs/.

clear; close all;

raiz = fullfile(fileparts(mfilename('fullpath')), '..');
dfig = fullfile(raiz, 'figs');

mat1 = fullfile(dfig, 'tons_idle_dc.mat');
mat2 = fullfile(dfig, 'tons_idle_dc_ddsm2.mat');

if ~exist(mat2, 'file')
    error('Arquivo %s nao encontrado. Rode tons_idle_dc_ddsm2.m primeiro.', mat2);
end

d1 = load(mat1);
d2 = load(mat2);

LW = 1.4;  MS = 7;  FSZ = 11;
cor_1a  = [0.20 0.45 0.75];
cor_2a  = [0.85 0.20 0.15];
cor_teo = [0.40 0.40 0.40];

dB = @(p) 10*log10(max(p, 1e-30));

%% ===============================================================
%  FIG. 15 — PANORAMA COMPARATIVO DE RUIDO DC (1a vs 2a Ordem)
%  ===============================================================
x1_g = d1.u_g / d1.FS;
x2_g = d2.u_g / d2.FS;

f15 = figure('Color', 'w', 'Position', [100 100 780 480]);
plot(x1_g, dB(d1.pn_g), 'LineWidth', 0.8, 'Color', cor_1a); hold on;
plot(x2_g, dB(d2.pn_g), 'LineWidth', 1.0, 'Color', cor_2a);

plot([0 0.95], dB(d1.Pn_teo)*[1 1], '--', 'LineWidth', LW, 'Color', [0.4 0.6 0.9]);
plot([0 0.95], dB(d2.Pn_teo2)*[1 1], '--', 'LineWidth', LW, 'Color', [0.9 0.4 0.4]);

xline(0.90, ':', 'Color', [0.2 0.2 0.2], 'LineWidth', LW);

grid on; box on; set(gca, 'FontSize', FSZ);
xlabel('entrada DC  x = u / FS'); ylabel('potencia de ruido na banda [dBFS]');
title('Panorama de Ruido DC: 1a vs 2a Ordem (200 codigos uniformes)');
legend({'1a ordem medido', '2a ordem medido', ...
        sprintf('modelo branco 1a ordem (%.1f dBFS)', dB(d1.Pn_teo)), ...
        sprintf('modelo branco 2a ordem (%.1f dBFS)', dB(d2.Pn_teo2)), ...
        'limite faixa especificada 2a ordem (|x| \le 0,90)'}, ...
       'Location', 'northwest', 'FontSize', FSZ-2);
xlim([0 0.95]); ylim([-120 -20]);

set(f15, 'PaperUnits', 'inches', 'PaperPosition', [0 0 7.8 4.8]);
print(f15, '-dpng', '-r300', fullfile(dfig, 'fig15_panorama_ordem1x2.png'));
print(f15, '-dpdf', fullfile(dfig, 'fig15_panorama_ordem1x2.pdf'));

%% ===============================================================
%  FIG. 16 — ZOOMS DOS TONS IDLE NA 2a ORDEM
%  ===============================================================
Z = numel(d2.zoom);
f16 = figure('Color', 'w', 'Position', [100 100 2100 760]);
for c = 1:Z
    zc = d2.zoom(c);
    xl = [min(zc.d) max(zc.d)];

    % Subplot superior: Ruido na banda
    subplot(2, Z, c);
    plot(zc.d, dB(zc.pn), '.-', 'Color', cor_2a, 'MarkerSize', 6); hold on;
    plot(xl, dB(d2.Pn_teo2)*[1 1], '--', 'Color', [0.8 0.4 0.4], 'LineWidth', 1.0);
    xlim(xl); ylim([-160 -10]); grid on; box on;
    title(sprintf('x = %s (P = %d)', zc.nome, zc.P), 'FontSize', 9);
    xlabel('desvio do centro [LSB]');
    if c == 1
        ylabel('ruido na banda [dBFS]');
        legend({'medido 2a ordem', 'ruido branco 2a ordem'}, ...
               'Location', 'south', 'FontSize', 7);
    end

    % Subplot inferior: Frequencia do tom idle
    subplot(2, Z, Z + c);
    fB = 1/(2*d2.OSR);
    plot(zc.d, zc.f / fB, '.-', 'Color', [0.15 0.55 0.15], 'MarkerSize', 6); hold on;
    plot(xl, [1 1], '--', 'Color', [0.4 0.4 0.4], 'LineWidth', 0.8);
    xlim(xl); ylim([0 2.5]); grid on; box on;
    xlabel('desvio do centro [LSB]');
    if c == 1
        ylabel('f_{tom} / f_B');
        legend({'f_{tom} medido', 'borda da banda f_B'}, ...
               'Location', 'north', 'FontSize', 7);
    end
end

set(f16, 'PaperUnits', 'inches', 'PaperPosition', [0 0 21.0 7.6]);
print(f16, '-dpng', '-r300', fullfile(dfig, 'fig16_zooms_ddsm2.png'));
print(f16, '-dpdf', fullfile(dfig, 'fig16_zooms_ddsm2.pdf'));

%% ===============================================================
%  FIG. 17 — COMPARACAO DIRETA EM x = 0 E x = 1/2
%  ===============================================================
f17 = figure('Color', 'w', 'Position', [100 100 880 420]);

% x = 0
subplot(1, 2, 1);
plot(d1.zoom(1).d, dB(d1.zoom(1).pn), 'LineWidth', LW, 'Color', cor_1a); hold on;
plot(d2.zoom(1).d, dB(d2.zoom(1).pn), 'LineWidth', LW, 'Color', cor_2a);
plot([-400 400], dB(d1.Pn_teo)*[1 1], ':', 'Color', cor_1a);
plot([-400 400], dB(d2.Pn_teo2)*[1 1], '--', 'Color', cor_2a);
xlim([-400 400]); ylim([-140 -20]); grid on; box on; set(gca, 'FontSize', FSZ-1);
xlabel('desvio de x = 0 [LSB]'); ylabel('ruido na banda [dBFS]');
title('Zoom em torno de x = 0');
legend({'1a ordem', '2a ordem', 'branco 1a', 'branco 2a'}, 'Location', 'south', 'FontSize', FSZ-2);

% x = 1/2
subplot(1, 2, 2);
plot(d1.zoom(4).d, dB(d1.zoom(4).pn), 'LineWidth', LW, 'Color', cor_1a); hold on;
plot(d2.zoom(4).d, dB(d2.zoom(4).pn), 'LineWidth', LW, 'Color', cor_2a);
plot([-400 400], dB(d1.Pn_teo)*[1 1], ':', 'Color', cor_1a);
plot([-400 400], dB(d2.Pn_teo2)*[1 1], '--', 'Color', cor_2a);
xlim([-400 400]); ylim([-140 -20]); grid on; box on; set(gca, 'FontSize', FSZ-1);
xlabel('desvio de x = 1/2 [LSB]'); ylabel('ruido na banda [dBFS]');
title('Zoom em torno de x = 1/2');
legend({'1a ordem', '2a ordem', 'branco 1a', 'branco 2a'}, 'Location', 'south', 'FontSize', FSZ-2);

set(f17, 'PaperUnits', 'inches', 'PaperPosition', [0 0 8.8 4.2]);
print(f17, '-dpng', '-r300', fullfile(dfig, 'fig17_comparativo_platos_ordem1x2.png'));
print(f17, '-dpdf', fullfile(dfig, 'fig17_comparativo_platos_ordem1x2.pdf'));

fprintf('\nFiguras de tons idle salvas em figs/:\n');
fprintf('  fig15_panorama_ordem1x2.png\n');
fprintf('  fig16_zooms_ddsm2.png\n');
fprintf('  fig17_comparativo_platos_ordem1x2.png\n');
