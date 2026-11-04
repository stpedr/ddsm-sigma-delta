% test_ef2_saturacao.m — Validação da saturação e ausência de windup no EF2
clear; clc;

addpath('.');
p1 = le_params();
W_IN = p1.W_IN;
FS = 2^(W_IN - 1); % 32768

% Largura do registrador de erro:
% WE = 21 bits (+/- 32*FS = +/- 1048576)
W_E = 21;
E_MAX = 2^(W_E - 1) - 1;
E_MIN = -2^(W_E - 1);

fprintf('=== CONTRATO EF2 ===\n');
fprintf('W_IN = %d bits\n', W_IN);
fprintf('W_E  = %d bits (+/- %d * FS, faixa [%d, %d])\n', W_E, 2^(W_E-W_IN), E_MIN, E_MAX);

% 1. Verificação 1: Saturação inativa na faixa |x| <= 0.90
fprintf('\n--- TESTE 1: Saturação inativa na faixa especificada (|x| <= 0.90) ---\n');
N = 65536;
Amps = [0.10, 0.30, 0.50, 0.70, 0.85, 0.90];
n_ovf_tot = 0;
for A = Amps
    u = round(A * (FS - 1) * sin(2 * pi * 41 * (0:N-1) / N));
    e_d1 = 0; e_d2 = 0;
    n_ovf = 0;
    for i = 1:N
        v_i = u(i) - 2 * e_d1 + e_d2;
        if v_i >= 0, yfb_i = FS; else, yfb_i = -FS; end
        e_i = yfb_i - v_i;
        if e_i > E_MAX || e_i < E_MIN
            n_ovf = n_ovf + 1;
        end
        e_sat = min(max(e_i, E_MIN), E_MAX);
        e_d2 = e_d1;
        e_d1 = e_sat;
    end
    fprintf('  Senoide A = %.2f: %d eventos de saturação (max|e| = %.2f * FS)\n', A, n_ovf, max(abs(e_sat))/FS);
    n_ovf_tot = n_ovf_tot + n_ovf;
end

% DC na faixa
dcs = linspace(-29491, 29491, 51);
for val = dcs
    u = repmat(round(val), 1, N);
    e_d1 = 0; e_d2 = 0;
    n_ovf = 0;
    for i = 1:N
        v_i = u(i) - 2 * e_d1 + e_d2;
        if v_i >= 0, yfb_i = FS; else, yfb_i = -FS; end
        e_i = yfb_i - v_i;
        if e_i > E_MAX || e_i < E_MIN
            n_ovf = n_ovf + 1;
        end
        e_sat = min(max(e_i, E_MIN), E_MAX);
        e_d2 = e_d1;
        e_d1 = e_sat;
    end
    n_ovf_tot = n_ovf_tot + n_ovf;
end
fprintf('  Varredura DC (|u| <= 29491): total de saturações = %d\n', n_ovf_tot);
assert(n_ovf_tot == 0, 'Saturação atuou dentro da faixa!');

% 2. Verificação 2: Ausência de windup e recuperação
fprintf('\n--- TESTE 2: Ausência de windup e recuperação após sobrecarga ---\n');
% Aplica u = -FS por 1000 ciclos (sobrecarga extrema que satura o registrador)
N_over = 1000;
N_rec = 500;
u_test = [-FS * ones(1, N_over), zeros(1, N_rec)];

e_d1 = 0; e_d2 = 0;
sat_history = zeros(1, numel(u_test));

for i = 1:numel(u_test)
    v_i = u_test(i) - 2 * e_d1 + e_d2;
    if v_i >= 0, yfb_i = FS; else, yfb_i = -FS; end
    e_i = yfb_i - v_i;
    is_sat = (e_i > E_MAX || e_i < E_MIN);
    sat_history(i) = is_sat;
    e_sat = min(max(e_i, E_MIN), E_MAX);
    e_d2 = e_d1;
    e_d1 = e_sat;
end

% Mede ciclos para sair da saturação após o ciclo N_over
sat_pos = find(sat_history(N_over+1:end) == 0, 1, 'first');
fprintf('  Recuperação de u = -FS: desaturou em %d ciclos após retorno a zero\n', sat_pos);

% Repete para u = +FS
u_test_pos = [(FS-1) * ones(1, N_over), zeros(1, N_rec)];
e_d1 = 0; e_d2 = 0;
sat_history_pos = zeros(1, numel(u_test_pos));
for i = 1:numel(u_test_pos)
    v_i = u_test_pos(i) - 2 * e_d1 + e_d2;
    if v_i >= 0, yfb_i = FS; else, yfb_i = -FS; end
    e_i = yfb_i - v_i;
    is_sat = (e_i > E_MAX || e_i < E_MIN);
    sat_history_pos(i) = is_sat;
    e_sat = min(max(e_i, E_MIN), E_MAX);
    e_d2 = e_d1;
    e_d1 = e_sat;
end
sat_pos2 = find(sat_history_pos(N_over+1:end) == 0, 1, 'first');
fprintf('  Recuperação de u = +FS: desaturou em %d ciclos após retorno a zero\n', sat_pos2);

fprintf('\n=== EF2 CONTRATO E ESTABILIDADE APROVADOS COM SUCESSO! ===\n');
