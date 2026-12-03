%% ddsm2_figuras_validacao.m
%  Gera as figuras de validacao e caracterizacao do DDSM de 2a ordem (CIFB),
%  comparando diretamente com a 1a ordem:
%
%  Fig. 12 — SQNR x OSR (2a ordem vs 1a ordem, contra as retas de 15 e 9 dB/oitava)
%  Fig. 13 — PSD normalizada (2a ordem vs 1a ordem, contra 40 e 20 dB/decada)
%  Fig. 14 — Excursao dos integradores w1 e w2 vs amplitude (seno e DC)
%
%  Salva PNG (300 dpi) e PDF vetorial em figs/.
%  Roda nativamente no Octave (env/octave.sh) e MATLAB.

clear; close all;

raiz = fullfile(fileparts(mfilename('fullpath')), '..');
dfig = fullfile(raiz, 'figs');
if ~exist(dfig,'dir'), mkdir(dfig); end

P2 = le_params('ddsm2');
P1 = le_params('ddsm1');

FS2 = 2^(P2.W_IN - 1);
FS1 = 2^(P1.W_IN - 1);
W_ACC1 = P1.W_IN + P1.GUARD;

N   = 2^16;
OSR = 64;
K   = 41;
A   = 0.50;
n   = 0:N-1;

LW = 1.4;  MS = 7;  FSZ = 11;

fprintf('--- Caracterizacao de 2a Ordem (Etapa 5) ---\n');

%% ===============================================================
%  1. SIMULACAO BASE (A = 0.50, K = 41, N = 65536)
%  ===============================================================
u2 = max(min(round(A * FS2 * sin(2*pi*K*n/N)), FS2-1), -FS2);
u1 = max(min(round(A * FS1 * sin(2*pi*K*n/N)), FS1-1), -FS1);

[y2, ex2, al2] = ddsm2(u2, P2);
y1 = ddsm1(u1, FS1, -2^(W_ACC1-1), 2^(W_ACC1-1)-1);

y2_bip = 2*y2 - 1;
y1_bip = 2*y1 - 1;

w = 0.35875 - 0.48829*cos(2*pi*n/N) + 0.14128*cos(4*pi*n/N) - 0.01168*cos(6*pi*n/N);
P2_all = abs(fft(y2_bip .* w)).^2; P2_all = P2_all(1:N/2);
P1_all = abs(fft(y1_bip .* w)).^2; P1_all = P1_all(1:N/2);

%% ===============================================================
%  FIG. 12 — SQNR x OSR (1a vs 2a Ordem)
%  ===============================================================
osr_v  = [16 32 64 128 256 512];
snr1_v = zeros(size(osr_v));
snr2_v = zeros(size(osr_v));
snrin_v = zeros(size(osr_v));

for j = 1:numel(osr_v)
    snr1_v(j)  = snr_banda(y1_bip,  N, K, osr_v(j));
    snr2_v(j)  = snr_banda(y2_bip,  N, K, osr_v(j));
    snrin_v(j) = snr_banda(u2 / FS2, N, K, osr_v(j));
end

% Regressoes lineares em log2(OSR)
p1 = polyfit(log2(osr_v), snr1_v, 1);
p2 = polyfit(log2(osr_v), snr2_v, 1);

% Retas teoricas: 9 dB/oitava para 1a ordem, 15 dB/oitava para 2a ordem
teo1 = snr1_v(1) + 30*log10(osr_v/osr_v(1));
teo2 = snr2_v(1) + 50*log10(osr_v/osr_v(1));

fprintf('\n[SQNR x OSR]\n');
fprintf('  OSR        :   16      32      64     128     256     512\n');
fprintf('  Input 16b  : %5.1f   %5.1f   %5.1f   %5.1f   %5.1f   %5.1f dB\n', snrin_v);
fprintf('  1a ordem   : %5.1f   %5.1f   %5.1f   %5.1f   %5.1f   %5.1f dB (inclinacao: %.2f dB/oitava, teo: 9.0)\n', ...
        snr1_v, p1(1));
fprintf('  2a ordem   : %5.1f   %5.1f   %5.1f   %5.1f   %5.1f   %5.1f dB (inclinacao: %.2f dB/oitava, teo: 15.0)\n', ...
        snr2_v, p2(1));
fprintf('  Vantagem 2a: %5.1f   %5.1f   %5.1f   %5.1f   %5.1f   %5.1f dB\n', snr2_v - snr1_v);

f12 = figure('Color','w','Position',[100 100 640 450]);
semilogx(osr_v, snrin_v, 'k-.', 'LineWidth', LW, 'MarkerSize', MS); hold on;
semilogx(osr_v, teo2, '--', 'LineWidth', LW, 'Color', [0.85 0.35 0.25]);
semilogx(osr_v, snr2_v, 's-', 'LineWidth', LW+0.5, 'MarkerSize', MS+1, ...
         'Color', [0.75 0.15 0.15], 'MarkerFaceColor', [0.9 0.4 0.4]);
semilogx(osr_v, teo1, ':', 'LineWidth', LW, 'Color', [0.35 0.55 0.85]);
semilogx(osr_v, snr1_v, 'o-', 'LineWidth', LW, 'MarkerSize', MS, ...
         'Color', [0.15 0.35 0.75], 'MarkerFaceColor', 'w');
grid on; box on;
set(gca,'XTick',osr_v,'XTickLabel',{'16','32','64','128','256','512'},'FontSize',FSZ);
xlabel('OSR'); ylabel('SQNR na banda [dB]');
title('Ganho de SQNR com OSR: 1a vs 2a Ordem (A = 0,50)');
legend({'Input 16b (piso de entrada, +3,0 dB/oit)', ...
        sprintf('2a ordem teorico: 15 dB/oitava'), ...
        sprintf('2a ordem medido: %.2f dB/oitava', p2(1)), ...
        sprintf('1a ordem teorico: 9 dB/oitava'), ...
        sprintf('1a ordem medido: %.2f dB/oitava', p1(1))}, ...
       'Location','northwest','FontSize',FSZ-1);
xlim([14 600]); ylim([25 130]);

set(f12,'PaperUnits','inches','PaperPosition',[0 0 6.4 4.5]);
print(f12,'-dpng','-r300',fullfile(dfig,'fig12_sqnr_osr_ordem1x2.png'));
print(f12,'-dpdf',fullfile(dfig,'fig12_sqnr_osr_ordem1x2.pdf'));

%% ===============================================================
%  FIG. 13 — PSD NORMALIZADA (1a vs 2a Ordem)
%  ===============================================================
f_n  = (0:N/2-1)/N;
P1dB = 10*log10(P1_all / max(P1_all));
P2dB = 10*log10(P2_all / max(P2_all));

% Retas de referencia
idx_anc = round(1e-3*N);
anc1    = mean(P1dB(max(idx_anc-50,2):idx_anc+50));
anc2    = mean(P2dB(max(idx_anc-50,2):idx_anc+50));
f_ref   = logspace(-3.2, -0.8, 50);
ref1    = anc1 + 20*log10(f_ref/1e-3);
ref2    = anc2 + 40*log10(f_ref/1e-3);

f13 = figure('Color','w','Position',[100 100 680 450]);
semilogx(f_n(2:end), P1dB(2:end), 'LineWidth', 0.4, 'Color', [0.45 0.65 0.90]); hold on;
semilogx(f_n(2:end), P2dB(2:end), 'LineWidth', 0.5, 'Color', [0.85 0.20 0.15]);
semilogx(f_ref, ref1, ':', 'LineWidth', LW, 'Color', [0.15 0.35 0.75]);
semilogx(f_ref, ref2, '--', 'LineWidth', LW+0.3, 'Color', [0.55 0.05 0.05]);

xline(1/(2*OSR), '-.', 'Color', [0.2 0.2 0.2], 'LineWidth', LW);
grid on; box on; set(gca,'FontSize',FSZ);
xlabel('frequencia normalizada f/f_s'); ylabel('PSD normalizada [dB]');
title(sprintf('Densidade Espectral: 1a Ordem (20 dB/dec) vs 2a Ordem (40 dB/dec)'));
legend({'PSD 1a ordem','PSD 2a ordem', ...
        'ref 1a ordem: 20 dB/decada','ref 2a ordem: 40 dB/decada', ...
        sprintf('borda da banda (OSR=%d)', OSR)}, ...
       'Location','northwest','FontSize',FSZ-1);
ylim([-160 5]); xlim([1e-4 0.5]);

set(f13,'PaperUnits','inches','PaperPosition',[0 0 6.8 4.5]);
print(f13,'-dpng','-r300',fullfile(dfig,'fig13_psd_ordem1x2.png'));
print(f13,'-dpdf',fullfile(dfig,'fig13_psd_ordem1x2.pdf'));

%% ===============================================================
%  FIG. 14 — EXCURSAO DOS INTEGRADORES NA FAIXA ESPECIFICADA
%  ===============================================================
A_v  = [0.05 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.85 0.90];
D_v  = [0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.85 0.90];

w1_sin = zeros(size(A_v));
w2_sin = zeros(size(A_v));
w1_dc  = zeros(size(D_v));
w2_dc  = zeros(size(D_v));

nn = 0:N-1;

for j = 1:numel(A_v)
    ui = max(min(round(A_v(j)*FS2*sin(2*pi*K*nn/N)), FS2-1), -FS2);
    [~, ex_s] = ddsm2(ui, P2);
    w1_sin(j) = max(abs(ex_s.w1));
    w2_sin(j) = max(abs(ex_s.w2));
end

for j = 1:numel(D_v)
    ui = repmat(round(D_v(j)*(FS2-1)), 1, N);
    [~, ex_d] = ddsm2(ui, P2);
    w1_dc(j) = max(abs(ex_d.w1));
    w2_dc(j) = max(abs(ex_d.w2));
end

f14 = figure('Color','w','Position',[100 100 680 450]);
plot(A_v, w1_sin/FS2, 'o-', 'LineWidth', LW, 'MarkerSize', MS, ...
     'Color', [0.15 0.55 0.15], 'MarkerFaceColor', 'w'); hold on;
plot(D_v, w1_dc/FS2,  's--', 'LineWidth', LW, 'MarkerSize', MS, ...
     'Color', [0.15 0.45 0.15], 'MarkerFaceColor', [0.7 0.9 0.7]);

plot(A_v, w2_sin/FS2, '^-', 'LineWidth', LW+0.5, 'MarkerSize', MS, ...
     'Color', [0.75 0.15 0.15], 'MarkerFaceColor', 'w');
plot(D_v, w2_dc/FS2,  'd--', 'LineWidth', LW+0.5, 'MarkerSize', MS, ...
     'Color', [0.75 0.15 0.15], 'MarkerFaceColor', [0.9 0.6 0.6]);

yline(8, ':', 'LineWidth', LW, 'Color', [0.15 0.55 0.15]);
yline(32, ':', 'LineWidth', LW, 'Color', [0.75 0.15 0.15]);

grid on; box on; set(gca,'FontSize',FSZ);
xlabel('amplitude da entrada |x| (fracao do fundo de escala)');
ylabel('max |w| / FS');
title('Excursao dos Integradores w_1 e w_2 na Faixa Especificada (|x| \le 0,90)');
legend({'w_1 senoide','w_1 DC','w_2 senoide','w_2 DC', ...
        'limite W_{I1}=19b (\pm 8 FS)','limite W_{I2}=21b (\pm 32 FS)'}, ...
       'Location','northwest','FontSize',FSZ-1);
xlim([0 0.95]); ylim([0 35]);

set(f14,'PaperUnits','inches','PaperPosition',[0 0 6.8 4.5]);
print(f14,'-dpng','-r300',fullfile(dfig,'fig14_excursao_w1_w2.png'));
print(f14,'-dpdf',fullfile(dfig,'fig14_excursao_w1_w2.pdf'));

fprintf('\nFiguras salvas em figs/:\n');
fprintf('  fig12_sqnr_osr_ordem1x2.png\n');
fprintf('  fig13_psd_ordem1x2.png\n');
fprintf('  fig14_excursao_w1_w2.png\n');
