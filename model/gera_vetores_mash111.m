% gera_vetores_mash111.m — Gera vetores de teste para o modulador MASH 1-1-1
clear; clc;

addpath('.');
P = le_params('ddsm_mash111');
W_IN = P.W_IN;
FS = 2^(W_IN - 1);
ACC_MAX = 2^(P.W_ACC - 1) - 1;
ACC_MIN = -2^(P.W_ACC - 1);

N = 65536;
dir_sim = fullfile(fileparts(mfilename('fullpath')), '..', 'sim');

function grava_vetor_mash(arq, u, s_dcl, P, extra)
    fid = fopen(arq, 'w');
    if fid < 0, error('Nao consegui abrir %s', arq); end
    fprintf(fid, '# W_IN=%d W_ACC=%d W_OUT=%d N=%d %s\n', P.W_IN, P.W_ACC, P.W_OUT, numel(u), extra);
    fprintf(fid, '%d %d\n', [u(:).'; s_dcl(:).']);
    fclose(fid);
    fprintf('Gravado: %s (%d amostras)\n', arq, numel(u));
end

% 1. Senoide nominal A = 0.50, K = 41
K = 41; n = 0:N-1;
u_sen = round(0.50 * (FS - 1) * sin(2 * pi * K * n / N));
[s_dcl, ~, ~, ~, ~] = ddsm_mash111(u_sen, FS, ACC_MIN, ACC_MAX);
grava_vetor_mash(fullfile(dir_sim, 'vetores_mash111.txt'), u_sen, s_dcl, P, 'OSR=64 A=0.50 K=41');

% 2. Senoide A = 0.90, K = 41
u_sen09 = round(0.90 * (FS - 1) * sin(2 * pi * K * n / N));
[s_dcl09, ~, ~, ~, ~] = ddsm_mash111(u_sen09, FS, ACC_MIN, ACC_MAX);
grava_vetor_mash(fullfile(dir_sim, 'vetores_mash111_a09.txt'), u_sen09, s_dcl09, P, 'OSR=64 A=0.90 K=41');

% 3. Rampa de fundo de escala
u_rampa = round(linspace(-FS, FS-1, N));
[s_dcl_rampa, ~, ~, ~, ~] = ddsm_mash111(u_rampa, FS, ACC_MIN, ACC_MAX);
grava_vetor_mash(fullfile(dir_sim, 'vetores_mash111_rampa.txt'), u_rampa, s_dcl_rampa, P, 'RAMPA FULL-SCALE');

% 4. Suítes DC
dcs = [0, 16384, 29491, 32767, -16384, -29491, -32768];
nomes = {'dc_00000', 'dc_16384', 'dc_29491', 'dc_32767', 'dc_m16384', 'dc_m29491', 'dc_m32768'};

for idx = 1:numel(dcs)
    val = dcs(idx);
    u_dc = repmat(val, 1, N);
    [s_dcl_dc, ~, ~, ~, ~] = ddsm_mash111(u_dc, FS, ACC_MIN, ACC_MAX);
    nome_arq = sprintf('vetores_mash111_%s.txt', nomes{idx});
    grava_vetor_mash(fullfile(dir_sim, nome_arq), u_dc, s_dcl_dc, P, sprintf('DC=%+d', val));
end

fprintf('\nTodos os 10 vetores de teste gerados com sucesso!\n');
