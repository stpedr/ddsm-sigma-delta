% test_mash111_estabilidade.m — Campanha de estabilidade e excursão do MASH 1-1-1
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

fprintf('=== 1. VARREDURA DE AMPLITUDE SENOIDAL (A de 0.1 a 0.99) ===\n');
Amps = [0.10, 0.30, 0.50, 0.70, 0.80, 0.90, 0.95, 0.99];
for A = Amps
    u = round(A * (FS - 1) * sin(2 * pi * 41 * (0:N-1) / N));
    [s_dcl, ~, ~, ~, acc_max] = ddsm_mash111(u, FS, ACC_MIN, ACC_MAX);
    sqnr = snr_banda(s_dcl, N, 41, 64);
    fprintf('A = %.2f: SQNR = %6.2f dB | max|w1| = %5d (%.2f*FS), max|w2| = %5d (%.2f*FS), max|w3| = %5d (%.2f*FS)\n', ...
        A, sqnr, acc_max(1), acc_max(1)/FS, acc_max(2), acc_max(2)/FS, acc_max(3), acc_max(3)/FS);
end

fprintf('\n=== 2. VARREDURA DC (inclusive extremos) ===\n');
dcs = [-FS, -29491, -16384, -252, 0, 252, 16384, 29491, FS-1];
for val = dcs
    u = repmat(val, 1, N);
    [s_dcl, ~, ~, ~, acc_max] = ddsm_mash111(u, FS, ACC_MIN, ACC_MAX);
    fprintf('DC = %+6d (%+.2f*FS): max|w1| = %5d (%.2f*FS), max|w2| = %5d (%.2f*FS), max|w3| = %5d (%.2f*FS)\n', ...
        val, val/FS, acc_max(1), acc_max(1)/FS, acc_max(2), acc_max(2)/FS, acc_max(3), acc_max(3)/FS);
end

fprintf('\n=== 3. RAMPA DE FUNDO DE ESCALA ===\n');
u_rampa = round(linspace(-FS, FS-1, N));
[s_dcl, ~, ~, ~, acc_max] = ddsm_mash111(u_rampa, FS, ACC_MIN, ACC_MAX);
fprintf('Rampa [-FS, +FS-1]: max|w1| = %5d (%.2f*FS), max|w2| = %5d (%.2f*FS), max|w3| = %5d (%.2f*FS)\n', ...
    acc_max(1), acc_max(1)/FS, acc_max(2), acc_max(2)/FS, acc_max(3), acc_max(3)/FS);
