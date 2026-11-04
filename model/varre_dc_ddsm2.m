function [snr, pn, n_ovf, err_media, f_tom] = varre_dc_ddsm2(u_v, N, OSR, P2)
% VARRE_DC_DDSM2  Roda o modulador de 2a ordem (ddsm2.m) com entrada DC constante
%   para cada codigo inteiro em u_v e mede, em cada ponto:
%     snr       : SNR na banda [dB] (snr_banda_dc.m)
%     pn        : potencia de ruido na banda, linear, relativa a FS^2
%     n_ovf     : ciclos com saturacao (w1 ou w2)
%     err_media : media da saida bipolar menos o DC de entrada
%     f_tom     : frequencia do tom idle de baixa frequencia, em fracao de fs
%                 (tom_idle.m); NaN se nao houver raia em f < fs/16

    FS = 2^(P2.W_IN - 1);
    K = numel(u_v);
    [snr, pn, n_ovf, err_media, f_tom] = deal(zeros(1, K));
    for j = 1:K
        x = u_v(j) / FS;
        [y, ~, al] = ddsm2(repmat(u_v(j), 1, N), P2);
        n_ovf(j) = al.n1 + al.n2;
        yb = 2*y - 1;
        [snr(j), pn(j)] = snr_banda_dc(yb, x, OSR);
        err_media(j) = mean(yb) - x;
        f_tom(j) = tom_idle(yb, x);
    end
end
