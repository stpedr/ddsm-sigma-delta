function [snr, pn, n_ovf, err_media, f_tom] = varre_dc_ef2(u_v, N, OSR, Pef)
% VARRE_DC_EF2  Roda o modulador de 2a ordem Error-Feedback (ddsm_ef2.m)
%   com entrada DC constante para cada codigo inteiro em u_v e mede:
%     snr       : SNR na banda [dB] (snr_banda_dc.m)
%     pn        : potencia de ruido na banda, linear, relativa a FS^2
%     n_ovf     : ciclos com saturacao (registradores de erro)
%     err_media : media da saida bipolar menos o DC de entrada
%     f_tom     : frequencia do tom idle de baixa frequencia (tom_idle.m)

    FS = 2^(Pef.W_IN - 1);
    K = numel(u_v);
    [snr, pn, n_ovf, err_media, f_tom] = deal(zeros(1, K));
    for j = 1:K
        x = u_v(j) / FS;
        [y, ~, al] = ddsm_ef2(repmat(u_v(j), 1, N), Pef);
        n_ovf(j) = al.n_ovf;
        yb = 2*y - 1;
        [snr(j), pn(j)] = snr_banda_dc(yb, x, OSR);
        err_media(j) = mean(yb) - x;
        f_tom(j) = tom_idle(yb, x);
    end
end
