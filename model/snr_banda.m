function SNR_dB = snr_banda(y_bip, N, K, OSR)
% SNR_BANDA  SNR na banda util para entrada SENOIDAL, com janela
%   Blackman-Harris de 4 termos (-92 dB de lobulos laterais) e
%   exclusao dos bins do tom (K+1 +/- 4). Substitui a janela Hann
%   para eliminar o piso artificial de vazamento espectral do ruido
%   conformado de alta frequencia para dentro da banda.
    n = (0:N-1);
    w = 0.35875 - 0.48829*cos(2*pi*n/(N-1)) + 0.14128*cos(4*pi*n/(N-1)) - 0.01168*cos(6*pi*n/(N-1));
    Y = fft(y_bip .* w);
    P = abs(Y(1:N/2)).^2;
    bin_banda = 2 : floor(N/(2*OSR));
    bin_tom   = (K+1) + (-4:4);
    Psig   = sum(P(bin_tom));
    Pruido = sum(P(bin_banda)) - sum(P(intersect(bin_tom, bin_banda)));
    SNR_dB = 10*log10(Psig / Pruido);
end
