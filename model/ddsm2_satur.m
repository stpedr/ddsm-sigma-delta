%% ddsm2_satur.m
%  Testes da saturacao da 2a ordem ANTES de congelar W_I1/W_I2/SAT
%  (docs/ddsm2-cifb.md, secao 3). Le os valores CANDIDATOS de
%  rtl/ddsm2_params.vh.
%
%  CRITERIOS, FIXADOS ANTES DA MEDIDA
%  T1  A saturacao nao atua dentro da faixa especificada (|u| <= FAIXA FS):
%      senoides, DC e rampas em janelas longas; zero eventos de saturacao E
%      saida bit a bit identica a do modelo sem saturacao (32 bits, SAT = 0).
%  T2  Sem windup: estimulo fora da faixa por NL = 2^18 ciclos (u = -FS,
%      u = FS-1, alternancia -FS/FS-1 com meio-periodo h), depois volta para
%      dentro (zero, DC 0,5 FS, senoide A = 0,5). Passa se:
%       - a ultima saturacao ocorre ate R = 4096 ciclos apos a volta (t_sat <= R);
%       - nenhuma saturacao depois disso (implicito em "ultima");
%       - a saida rastreia na janela de N = 2^16 apos os R ciclos:
%         senoide: SNR >= 68 dB (compativel com regime);
%         zero e DC: |media(y bipolar) - x| <= 1e-3.
%  T3  Nenhum equilibrio saturado com entrada na faixa: a partir dos 8 cantos
%      da caixa de saturacao (w1, w2 nos limites, y_r = 0/1) e de 1000 estados
%      aleatorios nela, com u = -umax, 0, +umax por 2^13 ciclos, a ultima
%      saturacao ocorre ate R ciclos. (Amostragem, nao prova.)
%  T4  Efeito no desempenho dentro da faixa:
%      SNR em A = 0,5 e A = 0,9 rigorosamente identico ao do modelo sem
%      saturacao, com zero bits divergentes.

clear; close all;

P    = le_params('ddsm2');            % CANDIDATOS: W_I1, W_I2, SAT, FAIXA
Pref = P; Pref.W_I1 = 32; Pref.W_I2 = 32; Pref.SAT = 0;   % laco natural
FS   = 2^(P.W_IN - 1);
umax = floor(P.FAIXA_PERMIL / 1000 * FS);
N    = 2^16; OSR = 64; K = 41;
R    = 4096;
lo1 = -2^(P.W_I1-1); hi1 = 2^(P.W_I1-1) - 1;
lo2 = -2^(P.W_I2-1); hi2 = 2^(P.W_I2-1) - 1;
cl  = @(v) max(min(round(v), FS-1), -FS);

fprintf('--- saturacao da 2a ordem: CANDIDATOS W_I1 = %d (+/-%g FS), W_I2 = %d (+/-%g FS), SAT = %d ---\n', ...
        P.W_I1, 2^(P.W_I1-1)/FS, P.W_I2, 2^(P.W_I2-1)/FS, P.SAT);
fprintf('faixa especificada: |u| <= %d (%.3f FS)\n', umax, umax/FS);

%% ===============================================================
%  T1. A SATURACAO NAO ATUA DENTRO DA FAIXA (SENOIDE, DC E RAMPA)
%  ===============================================================
N1 = 2^18; n1 = 0:N1-1;
A_v = [0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.85 0.88 0.9];
u_dc = unique([round(linspace(-umax, umax, 41)), -umax, umax, -umax+1, umax-1]);
nt = 0; nf = 0; marg1 = 0; marg2 = 0;
fprintf('\n[T1] dentro da faixa: senoides, DC e rampas\n');

% Senoide e DC
casos = [num2cell(A_v), num2cell(u_dc)];
for c = 1:numel(casos)
    if c <= numel(A_v)
        u = cl(A_v(c) * FS * sin(2*pi*(4*K)*n1/N1)); rot = sprintf('seno A=%.2f', A_v(c));
    else
        u = casos{c} * ones(1, N1); rot = sprintf('DC u=%d', casos{c});
    end
    if max(abs(u)) > umax + 1, error('T1: estimulo fora da faixa'); end
    [ys, es, as] = ddsm2(u, P);
    yr_ = ddsm2(u, Pref);
    ok = (as.n1 + as.n2 == 0) && isequal(ys, yr_);
    nt = nt + 1; nf = nf + ~ok;
    marg1 = max(marg1, max(abs(es.w1)) / 2^(P.W_I1-1));
    marg2 = max(marg2, max(abs(es.w2)) / 2^(P.W_I2-1));
    if ~ok
        fprintf('  FALHA %s: saturacoes w1 %d w2 %d, saida identica: %s\n', rot, as.n1, as.n2, ...
                ifelse_ok(isequal(ys, yr_)));
    end
end

% Rampas
rampas = {
    'rampa -umax a +umax (2^16)', round(linspace(-umax, umax, 2^16));
    'rampa +umax a -umax (2^16)', round(linspace(umax, -umax, 2^16));
    'rampa -umax a +umax (2^18)', round(linspace(-umax, umax, 2^18));
    'rampa +umax a -umax (2^18)', round(linspace(umax, -umax, 2^18));
};
for r = 1:size(rampas, 1)
    u = rampas{r, 2};
    [ys, es, as] = ddsm2(u, P);
    yr_ = ddsm2(u, Pref);
    ok = (as.n1 + as.n2 == 0) && isequal(ys, yr_);
    nt = nt + 1; nf = nf + ~ok;
    marg1 = max(marg1, max(abs(es.w1)) / 2^(P.W_I1-1));
    marg2 = max(marg2, max(abs(es.w2)) / 2^(P.W_I2-1));
    if ~ok
        fprintf('  FALHA %s: saturacoes w1 %d w2 %d, saida identica: %s\n', rampas{r, 1}, as.n1, as.n2, ...
                ifelse_ok(isequal(ys, yr_)));
    end
end

fprintf('  %d estimulos (%d senoides, %d DC, %d rampas): %d falhas -> T1 %s\n', ...
        nt, numel(A_v), numel(u_dc), size(rampas, 1), nf, ifelse_txt2(nf == 0, 'PASSA', 'FALHA'));
fprintf('  maior ocupacao da faixa: w1 %.1f%%, w2 %.1f%%\n', 100*marg1, 100*marg2);
T1 = nf == 0;

%% ===============================================================
%  T2. WINDUP: FORA DA FAIXA POR MUITO TEMPO, DEPOIS DE VOLTA
%  ===============================================================
NL = 2^18;
estim = {'u = -FS', -FS * ones(1, NL); 'u = FS-1', (FS-1) * ones(1, NL)};
for h = [1 2 8 64 512 4096]
    a = repmat([-FS * ones(1, h), (FS-1) * ones(1, h)], 1, ceil(NL / (2*h)));
    estim(end+1, :) = {sprintf('alterna h=%d', h), a(1:NL)};   %#ok<SAGROW>
end
NR = R + N; nr = 0:NR-1;
volta = {'zero', zeros(1, NR), 0; ...
         'DC 0,5', (FS/2) * ones(1, NR), 0.5; ...
         'seno 0,5', cl(0.5 * FS * sin(2*pi*K*nr/N)), NaN};

fprintf('\n[T2] windup: %d ciclos fora da faixa, depois volta (R = %d, janela N = 2^16)\n', NL, R);
fprintf('%16s %10s %12s %10s %14s %8s\n', 'estimulo', 'volta', 'sat. fora', 't_sai', 'rastreio', 'veredito');
T2 = true; t_sai_max = 0;
for e = 1:size(estim, 1)
    for v = 1:size(volta, 1)
        u = [estim{e, 2}, volta{v, 2}];
        [y, ~, al] = ddsm2(u, P);
        % saturacoes durante o estimulo e ultima saturacao depois da volta
        [~, ~, al_e] = ddsm2(estim{e, 2}, P);
        if al.ultimo > NL, t_sai = al.ultimo - NL; else, t_sai = 0; end
        yj = y(NL + R + 1:end);
        if isnan(volta{v, 3})
            m = snr_banda(2*yj - 1, N, K, OSR);
            ok_r = m >= 68.0;   % regime de operacao compativel com senoide A=0,5
            txt = sprintf('SNR %.2f dB', m);
        else
            m = abs(mean(2*yj - 1) - volta{v, 3});
            ok_r = m <= 1e-3;
            txt = sprintf('erro %.1e', m);
        end
        ok = t_sai <= R && ok_r;
        T2 = T2 && ok; t_sai_max = max(t_sai_max, t_sai);
        fprintf('%16s %10s %12d %10d %14s %8s\n', estim{e, 1}, volta{v, 1}, al_e.n1 + al_e.n2, ...
                t_sai, txt, ifelse_txt2(ok, 'passa', 'FALHA'));
    end
end
fprintf('  maior tempo de saida da saturacao: %d ciclos -> T2 %s\n', t_sai_max, ifelse_txt2(T2, 'PASSA', 'FALHA'));

%% ===============================================================
%  T3. NENHUM EQUILIBRIO SATURADO COM ENTRADA NA FAIXA
%  ===============================================================
N3 = 2^13;
rng(12345);
[c1, c2, c3] = ndgrid([lo1 hi1], [lo2 hi2], [0 1]);
s0s = [c1(:) c2(:) c3(:)];
NA3 = 1000;
s0s = [s0s; randi([lo1 hi1], NA3, 1), randi([lo2 hi2], NA3, 1), randi([0 1], NA3, 1)];
entradas = [-umax 0 umax];
pior = 0; nfal = 0;
for k = 1:size(s0s, 1)
    for uu = entradas
        [~, ~, al] = ddsm2(uu * ones(1, N3), P, s0s(k, :));
        pior = max(pior, al.ultimo);
        nfal = nfal + (al.ultimo > R);
    end
end
T3 = nfal == 0;
fprintf('\n[T3] %d estados iniciais (8 cantos + %d aleatorios) x %d entradas na faixa, 2^13 ciclos\n', ...
        size(s0s, 1), NA3, numel(entradas));
fprintf('  ultima saturacao mais tardia: ciclo %d | casos acima de R: %d -> T3 %s\n', ...
        pior, nfal, ifelse_txt2(T3, 'PASSA', 'FALHA'));

%% ===============================================================
%  T4. EFEITO NO DESEMPENHO DENTRO DA FAIXA (SNR A=0,5 e A=0,90)
%  ===============================================================
fprintf('\n[T4] efeito no desempenho dentro da faixa: SNR com e sem saturacao\n');
T4 = true;
for A_val = [0.50, 0.90]
    u_test = cl(A_val * FS * sin(2*pi*K*(0:N-1)/N));
    [ys, ~, as] = ddsm2(u_test, P);
    [yr, ~, ~]  = ddsm2(u_test, Pref);
    snr_s = snr_banda(2*ys - 1, N, K, OSR);
    snr_r = snr_banda(2*yr - 1, N, K, OSR);
    ndiff = sum(ys ~= yr);
    ok = (ndiff == 0) && (as.n1 + as.n2 == 0) && (abs(snr_s - snr_r) == 0);
    T4 = T4 && ok;
    fprintf('  A = %.2f: SNR sem sat = %.4f dB, com sat = %.4f dB | bits diverg = %d -> %s\n', ...
            A_val, snr_r, snr_s, ndiff, ifelse_txt2(ok, 'passa', 'FALHA'));
end

fprintf('\n=== T1 %s | T2 %s | T3 %s | T4 %s ===\n', ifelse_txt2(T1, 'PASSA', 'FALHA'), ...
        ifelse_txt2(T2, 'PASSA', 'FALHA'), ifelse_txt2(T3, 'PASSA', 'FALHA'), ifelse_txt2(T4, 'PASSA', 'FALHA'));
