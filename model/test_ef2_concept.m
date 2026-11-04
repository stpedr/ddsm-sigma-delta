% test_ef2_concept.m — Estudo conceitual do modulador Error-Feedback de 2a ordem (EF2)
clear; clc;

addpath('.');
p1 = le_params();
W_IN = p1.W_IN;
FS = 2^(W_IN - 1); % 32768

N = 65536;
OSR = 64;
A = 0.50;
K = 41;
n = 0:N-1;
u = round(A * (FS - 1) * sin(2 * pi * K * n / N));

% Alocacao
y = zeros(1, N);
yfb = zeros(1, N);
v = zeros(1, N);
e = zeros(1, N);

e_d1 = 0;
e_d2 = 0;

max_v = 0;
max_e = 0;

for i = 1:N
    % Filtro de erro: He(z) = 2*z^-1 - z^-2
    % v[n] = u[n] - He(z)*e[n] = u[n] - (2*e[n-1] - e[n-2])
    v_i = u(i) - 2 * e_d1 + e_d2;
    v(i) = v_i;
    max_v = max(max_v, abs(v_i));
    
    % Quantizador de 1 bit: sgn(v)
    % Decisão: y in {0,1}
    if v_i >= 0
        y(i) = 1;
        yfb_i = FS;
    else
        y(i) = 0;
        yfb_i = -FS;
    end
    yfb(i) = yfb_i;
    
    % Erro de quantização: e[n] = yfb[n] - v[n]
    e_i = yfb_i - v_i;
    e(i) = e_i;
    max_e = max(max_e, abs(e_i));
    
    % Atualização dos registradores de erro (atraso z^-1 e z^-2)
    e_d2 = e_d1;
    e_d1 = e_i;
end

fprintf('=== EXCURSÕES MÁXIMAS EF2 ===\n');
fprintf('max|v| = %d LSB (%.2f * FS)\n', max_v, max_v / FS);
fprintf('max|e| = %d LSB (%.2f * FS)\n', max_e, max_e / FS);

s = 2*y - 1;
sqnr = snr_banda(s, N, K, OSR);
fprintf('SQNR medido (OSR=%d, A=%.2f): %.2f dB\n', OSR, A, sqnr);

osrs = [16, 32, 64, 128, 256];
sqnrs = zeros(size(osrs));
for idx = 1:numel(osrs)
    sqnrs(idx) = snr_banda(s, N, K, osrs(idx));
    fprintf('  OSR = %3d: SQNR = %6.2f dB\n', osrs(idx), sqnrs(idx));
end
p = polyfit(log2(osrs(1:4)), sqnrs(1:4), 1);
fprintf('Inclinacao medida (OSR 16 a 128): %.2f dB/oitava (teorico: 15.0 dB/oitava)\n', p(1));
