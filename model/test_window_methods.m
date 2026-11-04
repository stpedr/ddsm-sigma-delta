% test_window_methods.m
pkg load signal;

N = 65536;
A = 0.50;
K = 41;
n = (0:N-1);
u = max(min(round(A * 32768 * sin(2 * pi * K * n / N)), 32767), -32768);

p1 = le_params();
[y1, ~, ~] = ddsm1(u, 32768, -2^17, 2^17-1);
s1 = 2*y1 - 1;

% Blackman-Harris 4-term
a0 = 0.35875; a1 = 0.48829; a2 = 0.14128; a3 = 0.01168;
w = a0 - a1*cos(2*pi*n/(N-1)) + a2*cos(4*pi*n/(N-1)) - a3*cos(6*pi*n/(N-1));

cg = sum(w);
eg = sum(w.^2);
enbw = N * eg / (cg^2);

fprintf('Coherent Gain (sum w / N): %.5f\n', cg / N);
fprintf('Energy Gain (sum w^2 / N): %.5f\n', eg / N);
fprintf('ENBW (bins): %.4f\n', enbw);

Y = fft(s1 .* w);
P = abs(Y(1:N/2)).^2;

osr = 64;
Nb = floor(N / (2*osr));
bin_banda = 2 : Nb;
bin_tom = (K+1) + (-4:4);
bin_ruido = setdiff(bin_banda, bin_tom);

% Metodo 1: Soma direta de bins (Parseval)
Psig1 = sum(P(bin_tom));
Pruido1 = sum(P(bin_ruido));
snr1 = 10 * log10(Psig1 / Pruido1);

% Metodo 2: Ganho coerente para sinal e ganho de energia para ruido
% Psig = 2 * |Y(K+1)|^2 / (cg^2); (ou amplitude do tom no bin K+1)
% Note: no bin K+1 exato, Y(K+1) tem quase toda a energia se o pico for coerente
Psig2 = (2 * abs(Y(K+1))^2) / (cg^2);
Pruido2 = (2 * sum(P(bin_ruido))) / (N * eg);
snr2 = 10 * log10(Psig2 / Pruido2);

% Metodo 3: Potencia teorica do sinal de entrada Psig = A^2 / 2
Psig3 = A^2 / 2;
Pruido3 = Pruido2;
snr3 = 10 * log10(Psig3 / Pruido3);

fprintf('Metodo 1 (Soma Parseval):       SNR = %.4f dB\n', snr1);
fprintf('Metodo 2 (Coherent Gain ratio): SNR = %.4f dB\n', snr2);
fprintf('Metodo 3 (Sinal teorico A^2/2): SNR = %.4f dB\n', snr3);
