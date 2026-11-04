% gera_vetores_ef2.m — Gera vetores de teste para o modulador Error-Feedback (EF2)
clear; clc;

addpath('.');
P = le_params('ddsm_ef2');
FS = 2^(P.W_IN - 1);
u_max_faixa = round(P.FAIXA_PERMIL * FS / 1000); % 29491

N = 65536;
dir_sim = fullfile(fileparts(mfilename('fullpath')), '..', 'sim');

% 1. Senoide nominal A = 0.50, K = 41
K = 41; n = 0:N-1;
u_sen = round(0.50 * (FS - 1) * sin(2 * pi * K * n / N));
[y_sen, ex, al] = ddsm_ef2(u_sen, P);
grava_vetores(fullfile(dir_sim, 'vetores_ef2.txt'), u_sen, y_sen, P, 'OSR=64 A=0.50 K=41');

% 2. Senoide borda da faixa A = 0.90, K = 41
u_sen09 = round(0.90 * (FS - 1) * sin(2 * pi * K * n / N));
[y_sen09, ex, al] = ddsm_ef2(u_sen09, P);
grava_vetores(fullfile(dir_sim, 'vetores_ef2_a09.txt'), u_sen09, y_sen09, P, 'OSR=64 A=0.90 K=41');

% 3. Rampa na faixa especificada [-29491, +29491]
u_rampa = round(linspace(-u_max_faixa, u_max_faixa, N));
[y_rampa, ex, al] = ddsm_ef2(u_rampa, P);
grava_vetores(fullfile(dir_sim, 'vetores_ef2_rampa.txt'), u_rampa, y_rampa, P, 'RAMPA NA FAIXA');

% 4. Suítes DC
dcs = [0, 16384, 29491, 32767, -16384, -29491, -32768];
nomes = {'dc_00000', 'dc_16384', 'dc_29491', 'dc_32767', 'dc_m16384', 'dc_m29491', 'dc_m32768'};

for idx = 1:numel(dcs)
    val = dcs(idx);
    u_dc = repmat(val, 1, N);
    [y_dc, ex, al] = ddsm_ef2(u_dc, P);
    nome_arq = sprintf('vetores_ef2_%s.txt', nomes{idx});
    grava_vetores(fullfile(dir_sim, nome_arq), u_dc, y_dc, P, sprintf('DC=%+d', val));
end

fprintf('Todos os vetores de teste do EF2 gerados com sucesso!\n');
