% test_mash111_pipelined.m — Validacao do MASH 1-1-1 PIPELINADO (exato para RTL)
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

% Sinais registrados (simulando bordas de clock)
% Em cada ciclo n:
% DUT le entradas nos registradores e calcula proximos estados
acc1 = 0; y1_r = 0; yfb1_r = -FS;
acc2 = 0; y2_r = 0; yfb2_r = -FS;
acc3 = 0; y3_r = 0; yfb3_r = -FS;

y1_hist = zeros(1, N);
y2_hist = zeros(1, N);
y3_hist = zeros(1, N);

max_acc1 = 0; max_acc2 = 0; max_acc3 = 0;

for i = 1:N
    % Amostra de entrada deste ciclo
    din1 = u(i);
    
    % Entradas dos estágios 2 e 3 vindas dos registradores do ciclo anterior:
    % u2[n] = -e1[n] = acc1[n] - yfb1[n]
    % u3[n] = -e2[n] = acc2[n] - yfb2[n]
    din2 = acc1 - yfb1_r;
    din3 = acc2 - yfb2_r;
    
    % === CÁLCULO COMBINACIONAL DOS PRÓXIMOS ESTADOS ===
    % Estágio 1 (idêntico ao ddsm1.v)
    acc1_nxt = acc1 + din1 - yfb1_r;
    if acc1_nxt > ACC_MAX, acc1_nxt = ACC_MAX;
    elseif acc1_nxt < ACC_MIN, acc1_nxt = ACC_MIN; end
    
    % Estágio 2
    acc2_nxt = acc2 + din2 - yfb2_r;
    if acc2_nxt > ACC_MAX, acc2_nxt = ACC_MAX;
    elseif acc2_nxt < ACC_MIN, acc2_nxt = ACC_MIN; end
    
    % Estágio 3
    acc3_nxt = acc3 + din3 - yfb3_r;
    if acc3_nxt > ACC_MAX, acc3_nxt = ACC_MAX;
    elseif acc3_nxt < ACC_MIN, acc3_nxt = ACC_MIN; end
    
    % === BORDA DE CLOCK (atualização síncrona) ===
    acc1 = acc1_nxt;
    y1_r = double(acc1 >= 0);
    if y1_r == 1, yfb1_r = FS; else, yfb1_r = -FS; end
    
    acc2 = acc2_nxt;
    y2_r = double(acc2 >= 0);
    if y2_r == 1, yfb2_r = FS; else, yfb2_r = -FS; end
    
    acc3 = acc3_nxt;
    y3_r = double(acc3 >= 0);
    if y3_r == 1, yfb3_r = FS; else, yfb3_r = -FS; end
    
    % Salva saídas pós-borda
    y1_hist(i) = yfb1_r;
    y2_hist(i) = yfb2_r;
    y3_hist(i) = yfb3_r;
    
    max_acc1 = max(max_acc1, abs(acc1));
    max_acc2 = max(max_acc2, abs(acc2));
    max_acc3 = max(max_acc3, abs(acc3));
end

fprintf('=== EXCURSÕES MÁXIMAS PIPELINADAS ===\n');
fprintf('max|acc1| = %d LSB (%.2f * FS)\n', max_acc1, max_acc1 / FS);
fprintf('max|acc2| = %d LSB (%.2f * FS)\n', max_acc2, max_acc2 / FS);
fprintf('max|acc3| = %d LSB (%.2f * FS)\n', max_acc3, max_acc3 / FS);

s1 = y1_hist / FS; % {-1, +1}
s2 = y2_hist / FS;
s3 = y3_hist / FS;

% Digital Cancellation Logic (DCL) com balanceamento de pipeline:
% Y_DCL(z) = z^-2 * S1(z) + z^-1 * (1 - z^-1) * S2(z) + (1 - z^-1)^2 * S3(z)
% S_DCL(z) = z^-2 * S1(z) + (z^-1 - z^-2) * S2(z) + (1 - 2*z^-1 + z^-2) * S3(z)
s_dcl = zeros(1, N);
for i = 3:N
    term1 = s1(i-2);
    term2 = s2(i-1) - s2(i-2);
    term3 = s3(i) - 2*s3(i-1) + s3(i-2);
    s_dcl(i) = term1 + term2 + term3;
end

fprintf('\n=== SAÍDA DCL PIPELINADA ===\n');
fprintf('min(s_dcl) = %d, max(s_dcl) = %d (níveis inteiros: %d níveis)\n', ...
    min(s_dcl(10:end)), max(s_dcl(10:end)), numel(unique(s_dcl(10:end))));

addpath('.');
sqnr = snr_banda(s_dcl, N, K, OSR);
fprintf('SQNR medido via snr_banda (OSR=%d, A=%.2f): %.2f dB\n', OSR, A, sqnr);

osrs = [16, 32, 64, 128];
sqnrs = zeros(size(osrs));
for idx_osr = 1:numel(osrs)
    sqnrs(idx_osr) = snr_banda(s_dcl, N, K, osrs(idx_osr));
    fprintf('OSR = %3d: SQNR = %.2f dB\n', osrs(idx_osr), sqnrs(idx_osr));
end
p = polyfit(log2(osrs(1:3)), sqnrs(1:3), 1);
fprintf('Inclinacao medida (OSR 16-64): %.2f dB/oitava (teorico: 21.07 dB/oitava)\n', p(1));
