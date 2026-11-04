P1 = le_params('ddsm1');
W_IN = P1.W_IN;
GUARD = P1.GUARD;
W_ACC = W_IN + GUARD;
FS = 2^(W_IN - 1);
ACC_MIN = -2^(W_ACC - 1);
ACC_MAX =  2^(W_ACC - 1) - 1;

N = 2^16; OSR = 64; A = 0.5; K = 41;
n = 0:N-1;
u = round(A * (FS - 1) * sin(2*pi*K*n/N));

[y1, acc1, ovf1] = ddsm1(u, FS, ACC_MIN, ACC_MAX);
yb1 = 2*y1 - 1;

fprintf('=== DDSM1 ===\n');
fprintf('snr_banda padrao (Hann, +/-3): %.2f dB\n', snr_banda(yb1, N, K, OSR));

P_rect = abs(fft(yb1)).^2; P_rect = P_rect(1:N/2);
bb = 2 : floor(N/(2*OSR));
bt_rect = K+1;
Ps_rect = P_rect(bt_rect);
Pn_rect = sum(P_rect(bb)) - Ps_rect;
fprintf('Retangular (K+1 exato): %.2f dB\n', 10*log10(Ps_rect / Pn_rect));

bt1 = (K+1) + (-1:1);
P_h = abs(fft(yb1 .* hann(N).')).^2; P_h = P_h(1:N/2);
Ps1 = sum(P_h(bt1));
Pn1 = sum(P_h(bb)) - sum(P_h(intersect(bt1, bb)));
fprintf('Hann (+/-1 bin): %.2f dB\n', 10*log10(Ps1 / Pn1));

% DDSM2 CIFB
P2 = le_params('ddsm2');
W1_MIN = -2^(P2.W_I1 - 1);
W1_MAX =  2^(P2.W_I1 - 1) - 1;
W2_MIN = -2^(P2.W_I2 - 1);
W2_MAX =  2^(P2.W_I2 - 1) - 1;

[y2, w1, w2, ovf2] = ddsm2(u, FS, W1_MIN, W1_MAX, W2_MIN, W2_MAX);
yb2 = 2*y2 - 1;

fprintf('\n=== DDSM2 CIFB ===\n');
fprintf('snr_banda padrao (Hann, +/-3): %.2f dB\n', snr_banda(yb2, N, K, OSR));

P2_rect = abs(fft(yb2)).^2; P2_rect = P2_rect(1:N/2);
Ps2_rect = P2_rect(bt_rect);
Pn2_rect = sum(P2_rect(bb)) - Ps2_rect;
fprintf('Retangular (K+1 exato): %.2f dB\n', 10*log10(Ps2_rect / Pn2_rect));

% Variando A no CIFB:
for aval = [0.45 0.50 0.52 0.55 0.60 0.70]
    uu = round(aval * (FS - 1) * sin(2*pi*K*n/N));
    [yy, ~, ~, ~] = ddsm2(uu, FS, W1_MIN, W1_MAX, W2_MIN, W2_MAX);
    fprintf('CIFB A=%.2f: %.2f dB\n', aval, snr_banda(2*yy - 1, N, K, OSR));
end

% EF2
PEF = le_params('ddsm_ef2');
WE_MIN = -2^(PEF.W_E - 1);
WE_MAX =  2^(PEF.W_E - 1) - 1;
[yef, ~, ~] = ddsm_ef2(u, FS, WE_MIN, WE_MAX);
fprintf('\n=== DDSM EF2 ===\n');
fprintf('EF2 A=0.50: %.2f dB\n', snr_banda(2*yef - 1, N, K, OSR));

% MASH 111
PM = le_params('ddsm_mash111');
WM_MIN = -2^(PM.W_ACC - 1);
WM_MAX =  2^(PM.W_ACC - 1) - 1;
[ymash, ~, ~] = ddsm_mash111(u, FS, WM_MIN, WM_MAX);
% saida ymash e de -7 a 7
fprintf('\n=== MASH 111 ===\n');
% Nota: normalizacao da saida para SNR
% Cada degrau de saida: sinal original tinha amplitude A*(FS-1)
% DCL ganho DC e 1, logo sinal na saida tem amplitude A? Vamos ver:
P_mash = abs(fft(ymash .* hann(N).')).^2; P_mash = P_mash(1:N/2);
Ps_m = sum(P_mash(bt1));
Pn_m = sum(P_mash(bb)) - sum(P_mash(intersect(bt1, bb)));
fprintf('MASH A=0.50: %.2f dB\n', 10*log10(Ps_m / Pn_m));
