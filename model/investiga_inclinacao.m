% Analise comparativa de NTF e Inclinacao: CIFB vs EF2
P_cifb = le_params('ddsm2');
P_ef2  = le_params('ddsm_ef2');

FS = 2^(P_cifb.W_IN - 1);
N = 2^16;
K = 41;
A = 0.5;
n = 0:N-1;
u = round(A * FS * sin(2*pi*K*n/N));

% 1. Simulacao CIFB
[y_cifb, ex_c, al_c, tr_c] = ddsm2(u, P_cifb);
yb_cifb = 2*y_cifb - 1;

% No CIFB, o erro aditivo no quantizador:
% yfb = FS*(2*yr-1). No instante n, w2 determinou y_cifb.
% O erro de quantizacao real e eq = fb - w2
% Mas vamos medir o SQNR para varios OSR:
osrs = [16 32 64 128 256];
snr_cifb = zeros(size(osrs));
snr_ef2  = zeros(size(osrs));

% 2. Simulacao EF2
[y_ef2, ex_e, al_e, tr_e] = ddsm_ef2(u, P_ef2);
yb_ef2 = 2*y_ef2 - 1;

for i = 1:numel(osrs)
    snr_cifb(i) = snr_banda(yb_cifb, N, K, osrs(i));
    snr_ef2(i)  = snr_banda(yb_ef2,  N, K, osrs(i));
end

p_cifb = polyfit(log2(osrs), snr_cifb, 1);
p_ef2  = polyfit(log2(osrs), snr_ef2,  1);

fprintf('=== INCLINACAO MEDIDA (OSR 16 a 256) ===\n');
fprintf('CIFB: %.3f dB/oitava\n', p_cifb(1));
fprintf('EF2:  %.3f dB/oitava\n', p_ef2(1));

% Para OSR 32 a 256 (como feito nas figuras de validacao)
p_cifb_32 = polyfit(log2(osrs(2:end)), snr_cifb(2:end), 1);
p_ef2_32  = polyfit(log2(osrs(2:end)), snr_ef2(2:end),  1);
fprintf('CIFB (OSR 32..256): %.3f dB/oitava\n', p_cifb_32(1));
fprintf('EF2  (OSR 32..256): %.3f dB/oitava\n', p_ef2_32(1));

% Valores de SQNR
for i = 1:numel(osrs)
    fprintf('OSR %3d | CIFB = %5.2f dB | EF2 = %5.2f dB | Dif = %+5.2f dB\n', ...
            osrs(i), snr_cifb(i), snr_ef2(i), snr_cifb(i) - snr_ef2(i));
end

% Agora vamos examinar a hipotese: truncamento de coeficientes vs ganho efetivo do quantizador k
% No CIFB, os coeficientes inteiros sao B1=1, A1=1, C1=1, A2=2.
% Todos sao potencias de 2 exatas! Nao ha truncamento nos coeficientes.
% Mas qual e o ganho efetivo k do quantizador no CIFB?
% y[n] = sgn(w2[n]). w2 tem variancia muito maior que 1.
% k = cov(y_bip, w2/FS) / var(w2/FS)
w2_norm = tr_c.w2 / FS;
k_eff_cifb = (yb_cifb * w2_norm') / (w2_norm * w2_norm');
fprintf('\nGanho efetivo do quantizador no CIFB k_eff = %.4f\n', k_eff_cifb);

% No EF2:
% v[n] = u - 2*e1 + e2. e = yfb - v.
v_norm = tr_e.v / FS;
k_eff_ef2 = (yb_ef2 * v_norm') / (v_norm * v_norm');
fprintf('Ganho efetivo do quantizador no EF2  k_eff = %.4f\n', k_eff_ef2);
