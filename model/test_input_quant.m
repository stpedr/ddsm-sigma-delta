% test_input_quant.m — Testar se o teto do MASH vem da quantizacao da entrada u de 16 bits
pkg load signal;

p1 = le_params();
FS = 2^(p1.W_IN - 1);
ACC_MAX1 = 2^(p1.W_IN + p1.GUARD - 1) - 1;
ACC_MIN1 = -2^(p1.W_IN + p1.GUARD - 1);

N = 65536;
A = 0.50;
K = 41;
n = (0:N-1);

% Caso 1: Entrada quantizada em 16 bits (como e no RTL)
u_16 = max(min(round(A * FS * sin(2 * pi * K * n / N)), FS-1), -FS);

% Caso 2: Entrada ideal sem quantizacao (ponto flutuante u_ideal)
u_ideal = A * FS * sin(2 * pi * K * n / N);

% Roda MASH para ambos os casos
[s3_16, ~, ~, ~, ~] = ddsm_mash111(u_16, FS, ACC_MIN1, ACC_MAX1);
[s3_ideal, ~, ~, ~, ~] = ddsm_mash111(u_ideal, FS, ACC_MIN1, ACC_MAX1);

% Janela Blackman-Harris 4-term
a0 = 0.35875; a1 = 0.48829; a2 = 0.14128; a3 = 0.01168;
w_bh4 = a0 - a1*cos(2*pi*n/(N-1)) + a2*cos(4*pi*n/(N-1)) - a3*cos(6*pi*n/(N-1));

% Janela Kaiser beta=18
w_k18 = kaiser(N, 18).';

osrs = [16, 32, 64, 128, 256, 512];

function snr = calc_snr(y, w, K, osr, N, ml)
    Y = fft(y .* w);
    P = abs(Y(1:N/2)).^2;
    bin_tom = (K+1) + (-ml:ml);
    bin_banda = 2 : floor(N/(2*osr));
    Psig = sum(P(bin_tom));
    Pruido = sum(P(bin_banda)) - sum(P(intersect(bin_tom, bin_banda)));
    snr = 10 * log10(Psig / Pruido);
end

fprintf('=== MASH COM ENTRADA QUANTIZADA (16 bits) vs IDEAL (Float) ===\n');
for i = 1:numel(osrs)
    snr_16_bh4(i)   = calc_snr(s3_16, w_bh4, K, osrs(i), N, 4);
    snr_ideal_bh4(i)= calc_snr(s3_ideal, w_bh4, K, osrs(i), N, 4);
    snr_16_k18(i)   = calc_snr(s3_16, w_k18, K, osrs(i), N, 7);
    snr_ideal_k18(i)= calc_snr(s3_ideal, w_k18, K, osrs(i), N, 7);
end

fprintf('OSR:          16      32      64     128     256     512\n');
fprintf('MASH 16b BH4: %6.2f  %6.2f  %6.2f  %6.2f  %6.2f  %6.2f\n', snr_16_bh4);
fprintf('MASH Flt BH4: %6.2f  %6.2f  %6.2f  %6.2f  %6.2f  %6.2f\n', snr_ideal_bh4);
fprintf('MASH 16b K18: %6.2f  %6.2f  %6.2f  %6.2f  %6.2f  %6.2f\n', snr_16_k18);
fprintf('MASH Flt K18: %6.2f  %6.2f  %6.2f  %6.2f  %6.2f  %6.2f\n', snr_ideal_k18);

p_ideal = polyfit(log2(osrs(1:5)), snr_ideal_bh4(1:5), 1);
fprintf('Inclinacao MASH Ideal BH4 [16..256]: %5.2f dB/oit (teo: 21.07)\n', p_ideal(1));
p_ideal6 = polyfit(log2(osrs), snr_ideal_bh4, 1);
fprintf('Inclinacao MASH Ideal BH4 [16..512]: %5.2f dB/oit (teo: 21.07)\n', p_ideal6(1));
