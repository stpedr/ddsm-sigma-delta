% test_ef2_estabilidade.m — Varredura de estabilidade e excursão do EF2
clear; clc;

addpath('.');
p1 = le_params();
W_IN = p1.W_IN;
FS = 2^(W_IN - 1);

N = 65536;

fprintf('=== 1. VARREDURA DE AMPLITUDE SENOIDAL (EF2) ===\n');
Amps = [0.10, 0.30, 0.50, 0.60, 0.70, 0.75, 0.80, 0.85, 0.90];
for A = Amps
    u = round(A * (FS - 1) * sin(2 * pi * 41 * (0:N-1) / N));
    e_d1 = 0; e_d2 = 0;
    max_v = 0; max_e = 0;
    y = zeros(1, N);
    
    for i = 1:N
        v_i = u(i) - 2 * e_d1 + e_d2;
        max_v = max(max_v, abs(v_i));
        if v_i >= 0, y_i = 1; yfb_i = FS; else, y_i = 0; yfb_i = -FS; end
        y(i) = y_i;
        e_i = yfb_i - v_i;
        max_e = max(max_e, abs(e_i));
        e_d2 = e_d1;
        e_d1 = e_i;
    end
    
    sqnr = snr_banda(2*y - 1, N, 41, 64);
    fprintf('A = %.2f: SQNR = %6.2f dB | max|v| = %7d (%.2f*FS), max|e| = %7d (%.2f*FS)\n', ...
        A, sqnr, max_v, max_v/FS, max_e, max_e/FS);
end

fprintf('\n=== 2. VARREDURA DC (EF2) ===\n');
dcs = [0, 4096, 8192, 10923, 16384, 24576, 29491, 31000, 32000, 32767];
for val = dcs
    u = repmat(val, 1, N);
    e_d1 = 0; e_d2 = 0;
    max_v = 0; max_e = 0;
    y = zeros(1, N);
    
    for i = 1:N
        v_i = u(i) - 2 * e_d1 + e_d2;
        max_v = max(max_v, abs(v_i));
        if v_i >= 0, y_i = 1; yfb_i = FS; else, y_i = 0; yfb_i = -FS; end
        y(i) = y_i;
        e_i = yfb_i - v_i;
        max_e = max(max_e, abs(e_i));
        e_d2 = e_d1;
        e_d1 = e_i;
    end
    fprintf('DC = %+6d (%+.2f*FS): max|v| = %7d (%.2f*FS), max|e| = %7d (%.2f*FS)\n', ...
        val, val/FS, max_v, max_v/FS, max_e, max_e/FS);
end
