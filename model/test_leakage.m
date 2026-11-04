% test_leakage.m — Investigacao da janela de FFT e piso de vazamento
pkg load signal;

p1 = le_params();
p2 = le_params('ddsm2');
pef = le_params('ddsm_ef2');
p3 = le_params('ddsm_mash111');

FS = 2^(p1.W_IN - 1);
ACC_MAX1 = 2^(p1.W_IN + p1.GUARD - 1) - 1;
ACC_MIN1 = -2^(p1.W_IN + p1.GUARD - 1);

N = 65536;
A = 0.50;
K = 41;
n = (0:N-1);
u = max(min(round(A * FS * sin(2 * pi * K * n / N)), FS-1), -FS);

[y1, ~, ~] = ddsm1(u, FS, ACC_MIN1, ACC_MAX1);
s1 = 2*y1 - 1;

[y2, ~, ~] = ddsm2(u, p2);
s2 = 2*y2 - 1;

[yef, ~, ~, ~] = ddsm_ef2(u, pef);
sef = 2*yef - 1;

[s3_dcl, ~, ~, ~, ~] = ddsm_mash111(u, FS, ACC_MIN1, ACC_MAX1);

% Teste com janelas diferentes:
% 1. Hann
w_hann = hann(N).';

% 2. Blackman-Harris 4-term
% a0 = 0.35875, a1 = 0.48829, a2 = 0.14128, a3 = 0.01168
a0 = 0.35875; a1 = 0.48829; a2 = 0.14128; a3 = 0.01168;
w_bh4 = a0 - a1*cos(2*pi*n/(N-1)) + a2*cos(4*pi*n/(N-1)) - a3*cos(6*pi*n/(N-1));

% 3. Kaiser beta = 15, beta = 18, beta = 20
w_kaiser15 = kaiser(N, 15).';
w_kaiser18 = kaiser(N, 18).';

osrs = [16, 32, 64, 128, 256, 512];

windows = { 'Hann', w_hann, 3;
            'Blackman-Harris 4-termo', w_bh4, 4;
            'Kaiser beta=15', w_kaiser15, 6;
            'Kaiser beta=18', w_kaiser18, 7 };

% Funcao de calculo de SQNR
% y: sinal
% w: janela
% mainlobe_bins: semi-largura do lobulo principal em torno de K+1
function snr = calc_snr(y, w, K, osr, N, ml_bins)
    % Ganho coerente e de energia
    cg = sum(w);
    eg = sum(w.^2);
    
    % FFT janelada
    Y = fft(y .* w);
    P = abs(Y(1:N/2)).^2;
    
    bin_tom = (K+1) + (-ml_bins:ml_bins);
    bin_banda = 2 : floor(N/(2*osr));
    
    % Psig pode ser medido pela potencia integrada no lobo principal normalizada por eg
    % ou pelo pico coerente normalizado por cg:
    % P_sig_coh = (2 * abs(Y(K+1))^2) / (cg^2);
    % P_ruido_eg = (2 * sum(P(setdiff(bin_banda, bin_tom)))) / (N * eg);
    % snr = 10 * log10(P_sig_coh / P_ruido_eg);
    
    % Metodo padrao com soma de bins:
    Psig = sum(P(bin_tom));
    Pruido = sum(P(bin_banda)) - sum(P(intersect(bin_tom, bin_banda)));
    snr = 10 * log10(Psig / Pruido);
end

for w_idx = 1:size(windows, 1)
    w_name = windows{w_idx, 1};
    w_vec = windows{w_idx, 2};
    ml = windows{w_idx, 3};
    
    sqnr1 = zeros(size(osrs));
    sqnr2 = zeros(size(osrs));
    sqnref = zeros(size(osrs));
    sqnr3 = zeros(size(osrs));
    
    for i = 1:numel(osrs)
        sqnr1(i)  = calc_snr(s1, w_vec, K, osrs(i), N, ml);
        sqnr2(i)  = calc_snr(s2, w_vec, K, osrs(i), N, ml);
        sqnref(i) = calc_snr(sef, w_vec, K, osrs(i), N, ml);
        sqnr3(i)  = calc_snr(s3_dcl, w_vec, K, osrs(i), N, ml);
    end
    
    fprintf('====================================================================\n');
    fprintf('JANELA: %s (ml_bins=+-%d)\n', w_name, ml);
    fprintf('====================================================================\n');
    fprintf('OSR:     16      32      64     128     256     512\n');
    fprintf('ddsm1:  %6.2f  %6.2f  %6.2f  %6.2f  %6.2f  %6.2f\n', sqnr1);
    fprintf('CIFB:   %6.2f  %6.2f  %6.2f  %6.2f  %6.2f  %6.2f\n', sqnr2);
    fprintf('EF2:    %6.2f  %6.2f  %6.2f  %6.2f  %6.2f  %6.2f\n', sqnref);
    fprintf('MASH:   %6.2f  %6.2f  %6.2f  %6.2f  %6.2f  %6.2f\n', sqnr3);
    
    % Calculo de inclinacoes em diferentes faixas
    ranges = { 'OSR [16..64]', 1:3;
               'OSR [16..128]', 1:4;
               'OSR [32..128]', 2:4;
               'OSR [16..256]', 1:5;
               'OSR [32..256]', 2:5;
               'OSR [16..512]', 1:6 };
               
    for r = 1:size(ranges, 1)
        lbl = ranges{r, 1};
        idx = ranges{r, 2};
        p1_fit = polyfit(log2(osrs(idx)), sqnr1(idx), 1);
        p2_fit = polyfit(log2(osrs(idx)), sqnr2(idx), 1);
        pef_fit = polyfit(log2(osrs(idx)), sqnref(idx), 1);
        p3_fit = polyfit(log2(osrs(idx)), sqnr3(idx), 1);
        fprintf('%-15s -> 1a: %5.2f | CIFB: %5.2f | EF2: %5.2f | MASH: %5.2f\n', ...
            lbl, p1_fit(1), p2_fit(1), pef_fit(1), p3_fit(1));
    end
    fprintf('\n');
end
