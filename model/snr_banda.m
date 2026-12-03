function SNR_dB = snr_banda(y_bip, N, K, OSR)
% SNR_BANDA  SNR na banda util para entrada SENOIDAL coerente, com janela
%   Blackman-Harris de 4 termos periodica (DFT-even, denominador N, -92 dB de
%   lobulos laterais) e exclusao dos bins do tom (K+1 +/- 4). Substitui a
%   janela Hann simetrica (N-1) para eliminar tanto o vazamento de borda do
%   proprio tom coerente (que limitava o piso instrumental em 116,0 dB) quanto
%   o vazamento espectral do ruido conformado fora da banda.
    n = (0:N-1);
    w = 0.35875 - 0.48829*cos(2*pi*n/N) + 0.14128*cos(4*pi*n/N) - 0.01168*cos(6*pi*n/N);
    Y = fft(y_bip .* w);
    P = abs(Y(1:N/2)).^2;
    bin_banda = 2 : floor(N/(2*OSR));
    bin_tom   = (K+1) + (-4:4);
    bin_ruido = setdiff(bin_banda, bin_tom);
    Psig   = sum(P(bin_tom));
    Pruido = sum(P(bin_ruido));
    SNR_dB = 10*log10(Psig / Pruido);
end
