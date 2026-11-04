% ddsm_mash111_validacao.m — Caracterização e validação do MASH 1-1-1
clear; clc;

addpath('.');
params1 = le_params();
W_IN = params1.W_IN;
GUARD = params1.GUARD;
W_ACC = W_IN + GUARD; % 18
FS = 2^(W_IN - 1);    % 32768
ACC_MAX = 2^(W_ACC - 1) - 1;
ACC_MIN = -2^(W_ACC - 1);

N = 65536;
OSR = 64;
A = 0.50;
K = 41;
n = 0:N-1;
u = round(A * (FS - 1) * sin(2 * pi * K * n / N));

fprintf('=== SIMULANDO MASH 1-1-1 (N=%d, OSR=%d, A=%.2f) ===\n', N, OSR, A);
[s_dcl, y1, y2, y3, acc_max] = ddsm_mash111(u, FS, ACC_MIN, ACC_MAX);

fprintf('Excursões máximas:\n');
fprintf('  Estágio 1: %6d LSB (%.2f * FS)\n', acc_max(1), acc_max(1)/FS);
fprintf('  Estágio 2: %6d LSB (%.2f * FS)\n', acc_max(2), acc_max(2)/FS);
fprintf('  Estágio 3: %6d LSB (%.2f * FS)\n', acc_max(3), acc_max(3)/FS);

% Verificação de níveis da saída DCL
niveis = unique(s_dcl(100:end));
fprintf('Níveis da saída DCL: %s (total: %d níveis)\n', mat2str(niveis), numel(niveis));

% Medição de SQNR
sqnr_64 = snr_banda(s_dcl, N, K, OSR);
fprintf('SQNR em OSR=64: %.2f dB (ENOB = %.1f bits)\n', sqnr_64, (sqnr_64 - 1.76)/6.02);

osrs = [16, 32, 64, 128, 256];
sqnrs = zeros(size(osrs));
for i = 1:numel(osrs)
    sqnrs(i) = snr_banda(s_dcl, N, K, osrs(i));
    fprintf('  OSR = %3d: SQNR = %6.2f dB\n', osrs(i), sqnrs(i));
end

p = polyfit(log2(osrs(1:3)), sqnrs(1:3), 1);
fprintf('Taxa de sobreamostragem (OSR 16 a 64): %.2f dB/oitava (teórico: 21.07 dB/oitava)\n', p(1));

% Comparação com 1a e 2a ordem
[y_ddsm1, ~, ~] = ddsm1(u, FS, ACC_MIN, ACC_MAX);
s_ddsm1 = 2*y_ddsm1 - 1;
sqnr_ddsm1 = snr_banda(s_ddsm1, N, K, OSR);

params2 = le_params('ddsm2');
[y_ddsm2, ~, ~] = ddsm2(u, params2);
s_ddsm2 = 2*y_ddsm2 - 1;
sqnr_ddsm2 = snr_banda(s_ddsm2, N, K, OSR);

fprintf('\n=== COMPARATIVO DIRETO EM OSR = 64 ===\n');
fprintf('  1a Ordem (ddsm1)     : %6.2f dB ( %4.1f bits)\n', sqnr_ddsm1, (sqnr_ddsm1 - 1.76)/6.02);
fprintf('  2a Ordem (ddsm2 CIFB): %6.2f dB ( %4.1f bits)  [+%4.1f dB sobre 1a]\n', ...
    sqnr_ddsm2, (sqnr_ddsm2 - 1.76)/6.02, sqnr_ddsm2 - sqnr_ddsm1);
fprintf('  3a Ordem (MASH 1-1-1): %6.2f dB ( %4.1f bits)  [+%4.1f dB sobre 2a, +%4.1f dB sobre 1a]\n', ...
    sqnr_64, (sqnr_64 - 1.76)/6.02, sqnr_64 - sqnr_ddsm2, sqnr_64 - sqnr_ddsm1);
