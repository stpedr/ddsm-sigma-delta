% test_mash111_dc_tons.m — Medição de tons idle / ruído DC no MASH 1-1-1
clear; clc;

addpath('.');
params1 = le_params();
W_IN = params1.W_IN;
FS = 2^(W_IN - 1);    % 32768
ACC_MAX = 2^(W_IN + params1.GUARD - 1) - 1;
ACC_MIN = -2^(W_IN + params1.GUARD - 1);

N = 65536;
OSR = 64;

centros = [0, 1/8, 1/4, 1/3, 1/2, 3/4];
fprintf('=== RUÍDO EM BANDA COM ENTRADA DC (MASH 1-1-1) ===\n');
fprintf('Piso branco teórico 3a ordem: ~ -105 dBFS\n\n');

for c = centros
    u_dc = round(c * FS);
    u = repmat(u_dc, 1, N);
    [s_dcl, ~, ~, ~, ~] = ddsm_mash111(u, FS, ACC_MIN, ACC_MAX);
    
    % Ruído na banda via snr_banda_dc (exclui o sinal DC = c)
    % snr_banda_dc(y, u_dc_norm, N, OSR)
    % Vamos verificar como snr_banda_dc calcula:
    x_dc = c;
    out_ac = s_dcl - mean(s_dcl);
    w = hann(N)';
    W1 = sum(w);
    W2 = sum(w.^2);
    Y = fft(out_ac .* w);
    P = abs(Y).^2 / (N * W2);
    P = P(1:N/2+1);
    P(2:end-1) = 2 * P(2:end-1);
    
    f_bins = 1:floor(N / (2 * OSR));
    p_ruido_banda = sum(P(f_bins));
    pn_dbfs = 10 * log10(p_ruido_banda);
    
    fprintf('Centro x = %4.2f (u = %+6d): Ruído na banda = %6.2f dBFS\n', c, u_dc, pn_dbfs);
end
