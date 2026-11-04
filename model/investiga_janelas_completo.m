% investiga_janelas_completo.m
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
u_16 = max(min(round(A * FS * sin(2 * pi * K * n / N)), FS-1), -FS);
u_flt = A * FS * sin(2 * pi * K * n / N);

% 1. DDSM1
[y1, ~, ~] = ddsm1(u_16, FS, ACC_MIN1, ACC_MAX1);
s1 = 2*y1 - 1;

% 2. CIFB
[y2, ~, ~] = ddsm2(u_16, p2);
s2 = 2*y2 - 1;

% 3. EF2
[yef, ~, ~, ~] = ddsm_ef2(u_16, pef);
sef = 2*yef - 1;

% 4. MASH 1-1-1 (entrada 16 bits RTL)
[s3_16, ~, ~, ~, ~] = ddsm_mash111(u_16, FS, ACC_MIN1, ACC_MAX1);

% 5. MASH 1-1-1 (entrada float sem quantizacao)
[s3_flt, ~, ~, ~, ~] = ddsm_mash111(u_flt, FS, ACC_MIN1, ACC_MAX1);

% Janelas
% Blackman-Harris 4-term
a0 = 0.35875; a1 = 0.48829; a2 = 0.14128; a3 = 0.01168;
w_bh4 = a0 - a1*cos(2*pi*n/(N-1)) + a2*cos(4*pi*n/(N-1)) - a3*cos(6*pi*n/(N-1));

w_hann = hann(N).';
w_k15 = kaiser(N, 15).';
w_k18 = kaiser(N, 18).';

janelas = { 'Hann', w_hann, 3;
            'Blackman-Harris 4-termo', w_bh4, 4;
            'Kaiser beta=15', w_k15, 6;
            'Kaiser beta=18', w_k18, 7 };

osrs = [16, 32, 64, 128, 256, 512];

function [snr, Psig, Pruido] = calc_snr_cg(y, w, K, osr, N, ml)
    cg = sum(w);
    eg = sum(w.^2);
    Y = fft(y .* w);
    P = abs(Y(1:N/2)).^2;
    
    bin_tom = (K+1) + (-ml:ml);
    bin_banda = 2 : floor(N/(2*osr));
    bin_ruido = setdiff(bin_banda, bin_tom);
    
    % Psig pelo ganho coerente no lobo principal:
    % Para incluir energia do lobo principal normalizada:
    Psig = (2 * sum(P(bin_tom))) / (N * eg);
    Pruido = (2 * sum(P(bin_ruido))) / (N * eg);
    snr = 10 * log10(Psig / Pruido);
end

for j = 1:size(janelas, 1)
    j_nome = janelas{j, 1};
    w = janelas{j, 2};
    ml = janelas{j, 3};
    
    sq1 = zeros(size(osrs));
    sq2 = zeros(size(osrs));
    sqef = zeros(size(osrs));
    sq3_16 = zeros(size(osrs));
    sq3_flt = zeros(size(osrs));
    
    for i = 1:numel(osrs)
        sq1(i) = calc_snr_cg(s1, w, K, osrs(i), N, ml);
        sq2(i) = calc_snr_cg(s2, w, K, osrs(i), N, ml);
        sqef(i) = calc_snr_cg(sef, w, K, osrs(i), N, ml);
        sq3_16(i) = calc_snr_cg(s3_16, w, K, osrs(i), N, ml);
        sq3_flt(i) = calc_snr_cg(s3_flt, w, K, osrs(i), N, ml);
    end
    
    fprintf('========================================================================\n');
    fprintf('JANELA: %s (ml_bins=+-%d)\n', j_nome, ml);
    fprintf('========================================================================\n');
    fprintf('OSR:          16      32      64     128     256     512\n');
    fprintf('1a ordem:    %6.2f  %6.2f  %6.2f  %6.2f  %6.2f  %6.2f\n', sq1);
    fprintf('2a CIFB:     %6.2f  %6.2f  %6.2f  %6.2f  %6.2f  %6.2f\n', sq2);
    fprintf('2a EF2:      %6.2f  %6.2f  %6.2f  %6.2f  %6.2f  %6.2f\n', sqef);
    fprintf('3a MASH 16b: %6.2f  %6.2f  %6.2f  %6.2f  %6.2f  %6.2f\n', sq3_16);
    fprintf('3a MASH Flt: %6.2f  %6.2f  %6.2f  %6.2f  %6.2f  %6.2f\n', sq3_flt);
    
    faixas = { 'OSR [16..64]',  1:3;
               'OSR [16..128]', 1:4;
               'OSR [16..256]', 1:5;
               'OSR [16..512]', 1:6;
               'OSR [32..128]', 2:4;
               'OSR [32..256]', 2:5;
               'OSR [32..512]', 2:6 };
               
    fprintf('\n--- Regressoes Lineares (dB/oitava) ---\n');
    fprintf('%-15s | %-8s | %-8s | %-8s | %-12s | %-12s\n', ...
        'Faixa OSR', '1a (teo 9)', 'CIFB(15)', 'EF2 (15)', 'MASH 16b', 'MASH Flt(21)');
    for f = 1:size(faixas, 1)
        f_lbl = faixas{f, 1};
        idx = faixas{f, 2};
        x_o = log2(osrs(idx));
        c1 = polyfit(x_o, sq1(idx), 1);
        c2 = polyfit(x_o, sq2(idx), 1);
        cef = polyfit(x_o, sqef(idx), 1);
        c3_16 = polyfit(x_o, sq3_16(idx), 1);
        c3_flt = polyfit(x_o, sq3_flt(idx), 1);
        fprintf('%-15s | %8.2f | %8.2f | %8.2f | %12.2f | %12.2f\n', ...
            f_lbl, c1(1), c2(1), cef(1), c3_16(1), c3_flt(1));
    end
    fprintf('\n');
end
