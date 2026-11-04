%% test_windup_detalhado.m
% Analise detalhada dos 3 testes solicitados pelo usuario para o fechamento
% do contrato da 2a ordem (item 3 -> item 4).

clear; close all;

P = le_params('ddsm2');
FS = 2^(P.W_IN - 1);
umax = floor(P.FAIXA_PERMIL / 1000 * FS);
Pref = P; Pref.W_I1 = 32; Pref.W_I2 = 32; Pref.SAT = 0; % sem saturacao

fprintf('=================================================================\n');
fprintf('VERIFICACOES DO CONTRATO DA 2a ORDEM (DDSM2)\n');
fprintf('Parametros: W_IN=%d, W_I1=%d, W_I2=%d, SAT=%d, FAIXA=%d permil (umax=%d)\n', ...
        P.W_IN, P.W_I1, P.W_I2, P.SAT, P.FAIXA_PERMIL, umax);
fprintf('Limites: w1 in [%d, %d] (+/-%.1f FS)\n', -2^(P.W_I1-1), 2^(P.W_I1-1)-1, 2^(P.W_I1-1)/FS);
fprintf('         w2 in [%d, %d] (+/-%.1f FS)\n', -2^(P.W_I2-1), 2^(P.W_I2-1)-1, 2^(P.W_I2-1)/FS);
fprintf('=================================================================\n\n');

%% ---------------------------------------------------------------
%  TESTE 1: SATURACAO INATIVA NA FAIXA (|x| <= 0,90)
%  Senoide, DC e Rampa
%  ---------------------------------------------------------------
fprintf('-----------------------------------------------------------------\n');
fprintf('1. SATURACAO INATIVA NA FAIXA (|x| <= 0,90)\n');
fprintf('-----------------------------------------------------------------\n');

% 1.1 Senoide
N_sen = 2^18; n_sen = 0:N_sen-1;
A_vec = [0.05 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.85 0.88 0.90];
K_vec = [13 41 71];
sat_sen_w1 = 0; sat_sen_w2 = 0; diff_sen = 0;
max_w1_sen = 0; max_w2_sen = 0;
n_sen_tests = 0;

for A = A_vec
    for K = K_vec
        u_sen = max(min(round(A * FS * sin(2*pi*K*n_sen/N_sen)), umax), -umax);
        [ys, es, as] = ddsm2(u_sen, P);
        yr = ddsm2(u_sen, Pref);
        sat_sen_w1 = sat_sen_w1 + as.n1;
        sat_sen_w2 = sat_sen_w2 + as.n2;
        diff_sen = diff_sen + any(ys ~= yr);
        max_w1_sen = max(max_w1_sen, max(abs(es.w1)));
        max_w2_sen = max(max_w2_sen, max(abs(es.w2)));
        n_sen_tests = n_sen_tests + 1;
    end
end
fprintf('  Senoides (%d testes, comprimentos 2^18):\n', n_sen_tests);
fprintf('    Saturacoes: w1 = %d, w2 = %d | Divergencias bit a bit: %d\n', ...
        sat_sen_w1, sat_sen_w2, diff_sen);
fprintf('    Pico w1: %d (%.2f FS, %.1f%% da faixa)\n', max_w1_sen, max_w1_sen/FS, 100*max_w1_sen/2^(P.W_I1-1));
fprintf('    Pico w2: %d (%.2f FS, %.1f%% da faixa)\n', max_w2_sen, max_w2_sen/FS, 100*max_w2_sen/2^(P.W_I2-1));

% 1.2 DC
N_dc = 2^18;
u_dc_vec = unique([-umax, -umax+1, round(linspace(-umax, umax, 101)), umax-1, umax]);
sat_dc_w1 = 0; sat_dc_w2 = 0; diff_dc = 0;
max_w1_dc = 0; max_w2_dc = 0;

for u_val = u_dc_vec
    u_dc = u_val * ones(1, N_dc);
    [ys, es, as] = ddsm2(u_dc, P);
    yr = ddsm2(u_dc, Pref);
    sat_dc_w1 = sat_dc_w1 + as.n1;
    sat_dc_w2 = sat_dc_w2 + as.n2;
    diff_dc = diff_dc + any(ys ~= yr);
    max_w1_dc = max(max_w1_dc, max(abs(es.w1)));
    max_w2_dc = max(max_w2_dc, max(abs(es.w2)));
end
fprintf('  DC (%d codigos em [-umax, +umax], comprimentos 2^18):\n', numel(u_dc_vec));
fprintf('    Saturacoes: w1 = %d, w2 = %d | Divergencias bit a bit: %d\n', ...
        sat_dc_w1, sat_dc_w2, diff_dc);
fprintf('    Pico w1: %d (%.2f FS, %.1f%% da faixa)\n', max_w1_dc, max_w1_dc/FS, 100*max_w1_dc/2^(P.W_I1-1));
fprintf('    Pico w2: %d (%.2f FS, %.1f%% da faixa)\n', max_w2_dc, max_w2_dc/FS, 100*max_w2_dc/2^(P.W_I2-1));

% 1.3 Rampa
sat_rmp_w1 = 0; sat_rmp_w2 = 0; diff_rmp = 0;
max_w1_rmp = 0; max_w2_rmp = 0;
rampas = {
    'subindo -umax a +umax (2^16)', round(linspace(-umax, umax, 2^16));
    'descendo +umax a -umax (2^16)', round(linspace(umax, -umax, 2^16));
    'subindo -umax a +umax (2^18)', round(linspace(-umax, umax, 2^18));
    'descendo +umax a -umax (2^18)', round(linspace(umax, -umax, 2^18));
    'zero a +umax (2^16)', round(linspace(0, umax, 2^16));
    'zero a -umax (2^16)', round(linspace(0, -umax, 2^16));
};
fprintf('  Rampas:\n');
for r = 1:size(rampas, 1)
    u_r = rampas{r, 2};
    [ys, es, as] = ddsm2(u_r, P);
    yr = ddsm2(u_r, Pref);
    sat_rmp_w1 = sat_rmp_w1 + as.n1;
    sat_rmp_w2 = sat_rmp_w2 + as.n2;
    diff_rmp = diff_rmp + any(ys ~= yr);
    max_w1_rmp = max(max_w1_rmp, max(abs(es.w1)));
    max_w2_rmp = max(max_w2_rmp, max(abs(es.w2)));
    fprintf('    %-30s: sat=[%d, %d], diff=%d, max_w1=%.2f FS, max_w2=%.2f FS\n', ...
            rampas{r, 1}, as.n1, as.n2, any(ys ~= yr), max(abs(es.w1))/FS, max(abs(es.w2))/FS);
end

t1_ok = (sat_sen_w1 + sat_sen_w2 + sat_dc_w1 + sat_dc_w2 + sat_rmp_w1 + sat_rmp_w2 == 0) && ...
        (diff_sen + diff_dc + diff_rmp == 0);
fprintf('  -> Veredito Teste 1: %s\n\n', ifelse_txt2(t1_ok, 'PASSA (SATURACAO TOTALMENTE INATIVA NA FAIXA)', 'FALHA'));

%% ---------------------------------------------------------------
%  TESTE 2: AUSENCIA DE WINDUP E RECUPERACAO
%  ---------------------------------------------------------------
fprintf('-----------------------------------------------------------------\n');
fprintf('2. AUSENCIA DE WINDUP E RECUPERACAO\n');
fprintf('-----------------------------------------------------------------\n');
% Definicao previa do criterio de recuperacao:
%  Envelope normal de operacao com entrada u=0 (secao 3 de docs/ddsm2-cifb.md):
%    |w1| <= 2*FS, |w2| <= 4*FS
%  Para qualquer retorno a uma entrada especificada |u| <= 0.9 FS:
%  - t_sat: numero de ciclos apos a volta ate w1 e w2 deixarem definitivamente a saturacao.
%  - t_env: numero de ciclos apos a volta ate w1 e w2 entrarem no envelope normal e nao sairem mais.
%  - t_toggle: ciclos ate a saida yr comutar pela primeira vez (evidencia de destravamento).
%  - Rastreamento: apos R = 4096 ciclos, erro medio |mean(y) - x| <= 1e-3 (para DC/zero)
%    ou SNR compativel com regime (> 68 dB para senoide).
%  - Ausencia de equilibrio saturado: estados partindo de todas as saturacoes saem em tempo finito.

NL = 2^18; % 262144 ciclos fora da faixa (tempo muito longo)
R = 4096;
N_jan = 2^16;
NR = R + N_jan;

% Estimulos de sobrecarga fora da faixa:
% Note: +FS em 16-bit com sinal e 32767 (FS-1)
estimulos = {
    'u = -FS (-32768)', -FS * ones(1, NL);
    'u = +FS (FS-1, +32767)', (FS - 1) * ones(1, NL);
    'alterna h=1 (rapida)', repmat([-FS, FS-1], 1, NL/2);
    'alterna h=2', repmat([-FS -FS (FS-1) (FS-1)], 1, NL/4);
    'alterna h=8', repmat([-FS*ones(1,8), (FS-1)*ones(1,8)], 1, NL/16);
    'alterna h=64', repmat([-FS*ones(1,64), (FS-1)*ones(1,64)], 1, NL/128);
    'alterna h=512', repmat([-FS*ones(1,512), (FS-1)*ones(1,512)], 1, NL/1024);
    'alterna h=4096', repmat([-FS*ones(1,4096), (FS-1)*ones(1,4096)], 1, NL/8192);
};

% Entradas de volta para dentro da faixa:
voltas = {
    'zero (u=0)', zeros(1, NR), 0, [2*FS, 4*FS];
    'DC u=+0,5 FS', round(0.5*FS) * ones(1, NR), 0.5, [3*FS, 6*FS];
    'DC u=-0,5 FS', round(-0.5*FS) * ones(1, NR), -0.5, [3*FS, 6*FS];
    'seno A=0,5', round(0.5*FS*sin(2*pi*41*(0:NR-1)/N_jan)), NaN, [3.5*FS, 8*FS];
};

fprintf('  Criterios fixados:\n');
fprintf('    - Sobrecarga por NL = %d ciclos fora da faixa.\n', NL);
fprintf('    - Limite maximo de recuperacao: R = %d ciclos.\n', R);
fprintf('    - t_sat: ciclos apos a volta ate cessar toda saturacao.\n');
fprintf('    - t_env: ciclos apos a volta ate entrar definitivamente no envelope.\n');
fprintf('    - t_tog: ciclos apos a volta ate a primeira comutacao da saida.\n\n');

fprintf('%-24s %-14s %7s %7s %7s %14s %8s\n', ...
        'Sobrecarga', 'Volta', 't_sat', 't_env', 't_tog', 'Rastreio', 'Status');

t2_all_ok = true;
max_t_sat_global = 0;
max_t_env_global = 0;

for e = 1:size(estimulos, 1)
    u_est = estimulos{e, 2};
    nom_est = estimulos{e, 1};
    for v = 1:size(voltas, 1)
        u_v = voltas{v, 2};
        nom_v = voltas{v, 1};
        target_mean = voltas{v, 3};
        env_lim = voltas{v, 4};
        
        u_total = [u_est, u_v];
        [y, ~, al, tr] = ddsm2(u_total, P);
        
        % Analise a partir do ponto de volta (amostra NL + 1)
        w1_pos = tr.w1(NL+1:end);
        w2_pos = tr.w2(NL+1:end);
        y_pos  = y(NL+1:end);
        
        % 1. t_sat: ultima saturacao apos a volta
        lo1 = -2^(P.W_I1-1); hi1 = 2^(P.W_I1-1)-1;
        lo2 = -2^(P.W_I2-1); hi2 = 2^(P.W_I2-1)-1;
        sat_mask = (w1_pos <= lo1) | (w1_pos >= hi1) | (w2_pos <= lo2) | (w2_pos >= hi2);
        idx_sat = find(sat_mask);
        if isempty(idx_sat)
            t_sat = 0;
        else
            t_sat = idx_sat(end);
        end
        
        % 2. t_env: entrada e permanencia no envelope
        fora_env = (abs(w1_pos) > env_lim(1)) | (abs(w2_pos) > env_lim(2));
        idx_env = find(fora_env);
        if isempty(idx_env)
            t_env = 0;
        else
            t_env = idx_env(end);
        end
        
        % 3. t_tog: primeiro toggle da saida em relacao ao ultimo estado antes da volta
        y_last = y(NL);
        idx_tog = find(y_pos ~= y_last, 1);
        if isempty(idx_tog)
            t_tog = Inf;
        else
            t_tog = idx_tog;
        end
        
        % 4. Rastreio na janela N_jan apos R ciclos
        y_jan = y_pos(R+1:end);
        if isnan(target_mean) % senoide
            snr_val = snr_banda(2*y_jan - 1, N_jan, 41, 64);
            txt_rastreio = sprintf('SNR %.2f dB', snr_val);
            ok_rastreio = snr_val > 68.0;
        else
            erro_dc = abs(mean(2*y_jan - 1) - target_mean);
            txt_rastreio = sprintf('err %.1e', erro_dc);
            ok_rastreio = erro_dc <= 1e-3;
        end
        
        passou = (t_sat <= R) && (t_env <= R) && (t_tog < Inf) && ok_rastreio;
        t2_all_ok = t2_all_ok && passou;
        max_t_sat_global = max(max_t_sat_global, t_sat);
        max_t_env_global = max(max_t_env_global, t_env);
        
        fprintf('%-24s %-14s %7d %7d %7d %14s %8s\n', ...
                nom_est, nom_v, t_sat, t_env, t_tog, txt_rastreio, ifelse_txt2(passou, 'passa', 'FALHA'));
    end
end
fprintf('\n  Maior t_sat medido: %d ciclos (limite R = %d)\n', max_t_sat_global, R);
fprintf('  Maior t_env medido: %d ciclos (limite R = %d)\n', max_t_env_global, R);
fprintf('  -> Veredito Teste 2 (Windup): %s\n\n', ifelse_txt2(t2_all_ok, 'PASSA', 'FALHA'));

%% ---------------------------------------------------------------
%  TESTE 2b: TESTE DE EQUILIBRIO SATURADO (Cantos da caixa de saturacao)
%  ---------------------------------------------------------------
fprintf('  Verificando ausencia de equilibrio saturado a partir dos 8 cantos + 1000 estados aleatorios:\n');
N3 = 2^13;
rng(12345);
[c1, c2, c3] = ndgrid([lo1 hi1], [lo2 hi2], [0 1]);
s0s = [c1(:) c2(:) c3(:)];
NA3 = 1000;
s0s = [s0s; randi([lo1 hi1], NA3, 1), randi([lo2 hi2], NA3, 1), randi([0 1], NA3, 1)];
entradas = [-umax 0 umax];
pior_desat = 0; nfal_desat = 0;
for k = 1:size(s0s, 1)
    for uu = entradas
        [~, ~, al_k] = ddsm2(uu * ones(1, N3), P, s0s(k, :));
        pior_desat = max(pior_desat, al_k.ultimo);
        nfal_desat = nfal_desat + (al_k.ultimo > R);
    end
end
fprintf('    Pior tempo para desaturar: %d ciclos | Casos acima de R: %d\n', pior_desat, nfal_desat);
t2b_ok = (nfal_desat == 0);
fprintf('  -> Veredito Equilibrio Saturado: %s\n\n', ifelse_txt2(t2b_ok, 'PASSA (SEM ESTADO DE EQUILIBRIO SATURADO)', 'FALHA'));

%% ---------------------------------------------------------------
%  TESTE 3: EFEITO NO DESEMPENHO DENTRO DA FAIXA
%  SNR em A = 0,5 e A = 0,90 (sem saturacao vs com saturacao)
%  ---------------------------------------------------------------
fprintf('-----------------------------------------------------------------\n');
fprintf('3. EFEITO NO DESEMPENHO DENTRO DA FAIXA (SNR com e sem saturacao)\n');
fprintf('-----------------------------------------------------------------\n');
N_snr = 2^16; K_snr = 41; OSR = 64;
n_snr = 0:N_snr-1;

amplitudes_teste = [0.50, 0.90];
fprintf('%-10s %16s %16s %12s %14s %10s\n', ...
        'Amplitude', 'SNR sem sat (dB)', 'SNR com sat (dB)', 'Delta (dB)', 'Bits diverg.', 'Sat. atuou');

t3_all_ok = true;
for A_val = amplitudes_teste
    u_test = max(min(round(A_val * FS * sin(2*pi*K_snr*n_snr/N_snr)), FS-1), -FS);
    
    % Modelo com saturacao (P)
    [y_sat, ~, al_sat] = ddsm2(u_test, P);
    snr_sat = snr_banda(2*y_sat - 1, N_snr, K_snr, OSR);
    
    % Modelo sem saturacao (Pref)
    [y_nosat, ~, al_nosat] = ddsm2(u_test, Pref);
    snr_nosat = snr_banda(2*y_nosat - 1, N_snr, K_snr, OSR);
    
    diff_bits = sum(y_sat ~= y_nosat);
    delta_snr = abs(snr_sat - snr_nosat);
    sat_atuou = (al_sat.n1 + al_sat.n2) > 0;
    
    passou_snr = (diff_bits == 0) && (delta_snr == 0) && (~sat_atuou);
    t3_all_ok = t3_all_ok && passou_snr;
    
    fprintf('A = %.2f     %16.4f %16.4f %12.4e %14d %10s\n', ...
            A_val, snr_nosat, snr_sat, delta_snr, diff_bits, ifelse_txt2(sat_atuou, 'SIM', 'NAO'));
end
fprintf('  -> Veredito Teste 3: %s\n\n', ifelse_txt2(t3_all_ok, 'PASSA (DESEMPENHO RIGOROSAMENTE IDENTICO)', 'FALHA'));

fprintf('=================================================================\n');
fprintf('RESUMO GERAL DAS TRES VERIFICACOES:\n');
fprintf('  1. Saturacao inativa na faixa (|x| <= 0,90): %s\n', ifelse_txt2(t1_ok, 'PASSA', 'FALHA'));
fprintf('  2. Ausencia de windup (recuperacao finita):  %s\n', ifelse_txt2(t2_all_ok && t2b_ok, 'PASSA', 'FALHA'));
fprintf('  3. Efeito no desempenho (A=0,5 e A=0,90):     %s\n', ifelse_txt2(t3_all_ok, 'PASSA', 'FALHA'));
fprintf('=================================================================\n');
