function [y, ex, al, tr] = ddsm_ef2(u, P, s0)
% DDSM_EF2  Modulador Delta-Sigma Digital de 2a ordem Error-Feedback (EF2).
%
%   [y, ex, al]     = ddsm_ef2(u, P)
%   [y, ex, al, tr] = ddsm_ef2(u, P)
%   [...]           = ddsm_ef2(u, P, s0)  estado inicial s0 = [e_d1 e_d2 y_r]
%
%   Entrada:
%     u : vetor de entrada em LSBs (inteiros com sinal em [-FS, +FS-1])
%     P : struct lida de le_params('ddsm_ef2')
%
%   Saídas:
%     y  : bitstream de saída em {0, 1} (saída registrada, latência 1 ciclo)
%     ex : excursão de v e de e (valores mínimos e máximos)
%     al : alarmes de saturação
%     tr : trajetórias de v e de e
%
%   Equações do laço:
%     v[n] = u[n] - 2*e[n-1] + e[n-2]
%     y[n] = (v[n] >= 0)
%     yfb[n] = +FS se y[n]=1 senão -FS
%     e[n] = yfb[n] - v[n]
%     NTF(z) = (1 - z^-1)^2
%     STF(z) = z^-1

    if nargin < 2, P = le_params('ddsm_ef2'); end
    if nargin < 3, s0 = [0 0 0]; end

    FS = 2^(P.W_IN - 1);
    W_E = P.W_E;
    E_MAX = 2^(W_E - 1) - 1;
    E_MIN = -2^(W_E - 1);

    N = numel(u);
    y = zeros(1, N);

    e_d1 = s0(1);
    e_d2 = s0(2);
    y_r  = s0(3);

    v_min = 0; v_max = 0;
    e_min = 0; e_max = 0;
    n_ovf = 0;

    quer_tr = (nargout >= 4);
    if quer_tr
        tr.v = zeros(1, N);
        tr.e = zeros(1, N);
    end

    for i = 1:N
        % Filtro FIR de erro: He(z) = 2*z^-1 - z^-2
        % v[n] = u[n] - 2*e[n-1] + e[n-2]
        v_i = u(i) - 2 * e_d1 + e_d2;
        
        v_min = min(v_min, v_i);
        v_max = max(v_max, v_i);

        % Decisão do quantizador de 1 bit
        if v_i >= 0
            y_comb = 1;
            yfb = FS;
        else
            y_comb = 0;
            yfb = -FS;
        end

        % Erro de quantização
        e_i = yfb - v_i;

        % Saturação preventiva
        if P.SAT
            if e_i > E_MAX
                e_sat = E_MAX; n_ovf = n_ovf + 1;
            elseif e_i < E_MIN
                e_sat = E_MIN; n_ovf = n_ovf + 1;
            else
                e_sat = e_i;
            end
        else
            e_sat = e_i;
        end

        e_min = min(e_min, e_sat);
        e_max = max(e_max, e_sat);

        if quer_tr
            tr.v(i) = v_i;
            tr.e(i) = e_sat;
        end

        % Borda de clock: atualiza registradores de erro e saída registrada
        e_d2 = e_d1;
        e_d1 = e_sat;
        y_r  = y_comb;

        y(i) = y_r;
    end

    ex.v = [v_min, v_max];
    ex.e = [e_min, e_max];
    al.n_ovf = n_ovf;
end
