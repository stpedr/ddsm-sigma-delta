% test_mash111_concept.m — Validacao conceitual do DDSM MASH 1-1-1
clear; clc;

W_IN = 16;
FS = 2^(W_IN - 1); % 32768
GUARD = 2;
W_ACC = W_IN + GUARD; % 18
ACC_MAX = 2^(W_ACC - 1) - 1;
ACC_MIN = -2^(W_ACC - 1);

N = 65536;
OSR = 64;
A = 0.50;
K = 41;
n = 0:N-1;
u = round(A * (FS - 1) * sin(2 * pi * K * n / N));

y1 = zeros(1, N); y2 = zeros(1, N); y3 = zeros(1, N);
yfb1 = zeros(1, N); yfb2 = zeros(1, N); yfb3 = zeros(1, N);

w1 = 0; yfb1_prev = -FS;
w2 = 0; yfb2_prev = -FS;
w3 = 0; yfb3_prev = -FS;

max_w1 = 0; max_w2 = 0; max_w3 = 0;

for i = 1:N
    % Estágio 1
    w1 = w1 + (u(i) - yfb1_prev);
    if w1 > ACC_MAX, w1 = ACC_MAX; elseif w1 < ACC_MIN, w1 = ACC_MIN; end
    y1(i) = double(w1 >= 0);
    if y1(i) == 1, yfb1(i) = FS; else, yfb1(i) = -FS; end
    yfb1_prev = yfb1(i);
    max_w1 = max(max_w1, abs(w1));
    
    % u2 = -e1 = w1 - yfb1
    u2 = w1 - yfb1(i);
    
    % Estágio 2
    w2 = w2 + (u2 - yfb2_prev);
    if w2 > ACC_MAX, w2 = ACC_MAX; elseif w2 < ACC_MIN, w2 = ACC_MIN; end
    y2(i) = double(w2 >= 0);
    if y2(i) == 1, yfb2(i) = FS; else, yfb2(i) = -FS; end
    yfb2_prev = yfb2(i);
    max_w2 = max(max_w2, abs(w2));
    
    % u3 = -e2 = w2 - yfb2
    u3 = w2 - yfb2(i);
    
    % Estágio 3
    w3 = w3 + (u3 - yfb3_prev);
    if w3 > ACC_MAX, w3 = ACC_MAX; elseif w3 < ACC_MIN, w3 = ACC_MIN; end
    y3(i) = double(w3 >= 0);
    if y3(i) == 1, yfb3(i) = FS; else, yfb3(i) = -FS; end
    yfb3_prev = yfb3(i);
    max_w3 = max(max_w3, abs(w3));
end

fprintf('=== EXCURSÕES MÁXIMAS ===\n');
fprintf('max|w1| = %d LSB (%.2f * FS)\n', max_w1, max_w1 / FS);
fprintf('max|w2| = %d LSB (%.2f * FS)\n', max_w2, max_w2 / FS);
fprintf('max|w3| = %d LSB (%.2f * FS)\n', max_w3, max_w3 / FS);

s1 = yfb1 / FS;
s2 = yfb2 / FS;
s3 = yfb3 / FS;

% DCL: S_DCL = S1 + (1 - z^-1)*S2 + (1 - z^-1)^2*S3
s_dcl = zeros(1, N);
for i = 3:N
    term1 = s1(i);
    term2 = s2(i) - s2(i-1);
    term3 = s3(i) - 2*s3(i-1) + s3(i-2);
    s_dcl(i) = term1 + term2 + term3;
end

fprintf('\n=== SAÍDA DCL ===\n');
fprintf('min(s_dcl) = %d, max(s_dcl) = %d (níveis inteiros: %d níveis)\n', ...
    min(s_dcl(10:end)), max(s_dcl(10:end)), numel(unique(s_dcl(10:end))));

% Medição de SQNR
% Na função snr_banda:
% Vamos chamar snr_banda do projeto!
addpath('.');
sqnr = snr_banda(s_dcl, N, K, OSR);
fprintf('SQNR medido via snr_banda (OSR=%d, A=%.2f): %.2f dB\n', OSR, A, sqnr);

fprintf('\n=== VARREDURA DE OSR ===\n');
osrs = [16, 32, 64, 128];
sqnrs = zeros(size(osrs));
for idx_osr = 1:numel(osrs)
    sqnrs(idx_osr) = snr_banda(s_dcl, N, K, osrs(idx_osr));
    fprintf('OSR = %3d: SQNR = %.2f dB\n', osrs(idx_osr), sqnrs(idx_osr));
end
p = polyfit(log2(osrs), sqnrs, 1);
fprintf('Inclinacao medida: %.2f dB/oitava (teorico: 21.0 dB/oitava)\n', p(1));

