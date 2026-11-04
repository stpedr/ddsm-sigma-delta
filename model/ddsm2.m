function [y, ex, al, tr] = ddsm2(u, P, s0)
% DDSM2  Modulador de 2a ordem (CIFB, Boser-Wooley), aritmetica inteira.
%   [y, ex, al]     = ddsm2(u, P)
%   [y, ex, al, tr] = ddsm2(u, P)       tambem devolve a trajetoria tr.w1, tr.w2
%                                       (estado apos cada atualizacao)
%   [...]           = ddsm2(u, P, s0)   estado inicial s0 = [w1 w2 y_r]
%                                       (padrao: reset, [0 0 0])
%   u  : entrada em LSBs (inteiros com sinal)
%   P  : le_params('ddsm2'): coeficientes, larguras W_I1/W_I2 e SAT
%   y  : saida em {0,1}, o registro de saida a cada ciclo
%   ex : excursao de cada integrador (valores de registro):
%        ex.w1 = [min max], ex.w2 = [min max]
%   al : eventos de faixa de cada integrador, em ciclos:
%        al.n1, al.n2 = ciclos em que a soma (larga) caiu fora de
%                       [-2^(W-1), 2^(W-1)-1]
%        al.primeiro, al.ultimo = primeira e ultima amostra com evento (0 = nenhum)
%        Com SAT = 0 o evento e ALARME: o integrador segue livre (double e
%        exato ate 2^53) e o alarme so conta. Com SAT = 1 o evento e a
%        SATURACAO atuando: o registro e limitado a faixa.
%
%   A soma e feita LARGA e so depois saturada (armadilha registrada na 1a
%   ordem: somar ja na largura final faria o valor dar a volta antes de a
%   saturacao ve-lo).
%
%   Unica implementacao do laco de 2a ordem em ponto fixo. Mesma convencao
%   de registro da 1a ordem (ddsm1.m / rtl/ddsm1.v):
%     fb  = +FS se y_r = 1, -FS se y_r = 0
%     w1 <- sat1(w1 + B1 u  - A1 fb)
%     w2 <- sat2(w2 + C1 w1 - A2 fb)   (w1 ANTES da atualizacao)
%     y_r <- (w2 >= 0)                 (w2 DEPOIS da atualizacao)
%   Reset: w1 = w2 = 0, y_r = 0.

    FS   = 2^(P.W_IN - 1);
    lo1 = -2^(P.W_I1 - 1); hi1 = 2^(P.W_I1 - 1) - 1;
    lo2 = -2^(P.W_I2 - 1); hi2 = 2^(P.W_I2 - 1) - 1;
    sat = isfield(P, 'SAT') && P.SAT ~= 0;

    N  = numel(u);
    y  = zeros(1, N);
    if nargin < 3 || isempty(s0), s0 = [0 0 0]; end
    w1 = s0(1); w2 = s0(2); yr = s0(3);
    ex.w1 = [w1 w1]; ex.w2 = [w2 w2];
    al.n1 = 0; al.n2 = 0; al.primeiro = 0; al.ultimo = 0;
    guarda = nargout > 3;
    if guarda, tr.w1 = zeros(1, N); tr.w2 = zeros(1, N); end

    for i = 1:N
        if yr, fb = FS; else, fb = -FS; end
        w1n = w1 + P.B1*u(i) - P.A1*fb;      % soma larga
        w2n = w2 + P.C1*w1   - P.A2*fb;      % soma larga
        f1 = (w1n < lo1) || (w1n > hi1);
        f2 = (w2n < lo2) || (w2n > hi2);
        if sat
            w1n = min(max(w1n, lo1), hi1);
            w2n = min(max(w2n, lo2), hi2);
        end
        w1 = w1n; w2 = w2n;
        yr  = double(w2 >= 0);
        y(i) = yr;
        if guarda, tr.w1(i) = w1; tr.w2(i) = w2; end

        ex.w1 = [min(ex.w1(1), w1), max(ex.w1(2), w1)];
        ex.w2 = [min(ex.w2(1), w2), max(ex.w2(2), w2)];
        if f1 || f2
            al.n1 = al.n1 + f1; al.n2 = al.n2 + f2;
            if al.primeiro == 0, al.primeiro = i; end
            al.ultimo = i;
        end
    end
end
