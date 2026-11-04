%% gera_vetores_rampa_ddsm1.m
%  Gera vetores de teste para rampa na 1a ordem (fundo de escala, -FS a FS-1)
%  e grava em sim/vetores_rampa.txt.

clear; close all;
P = le_params();
W_IN = P.W_IN;
W_ACC = W_IN + P.GUARD;
FS = 2^(W_IN - 1);
ACC_MAX = 2^(W_ACC - 1) - 1;
ACC_MIN = -2^(W_ACC - 1);
N = 2^16;

u = round(linspace(-FS, FS-1, N));
[y, acc_max, ovf] = ddsm1(u, FS, ACC_MIN, ACC_MAX);

arq = fullfile(fileparts(mfilename('fullpath')), '..', 'sim', 'vetores_rampa.txt');
grava_vetores(arq, u, y, W_IN, W_ACC, sprintf('rampa -FS a FS-1, N=%d', N));
fprintf('Vetores de rampa (1a ordem) gravados em %s\n', arq);
fprintf('  |acc|max = %d (%.2f x FS) | ovf = %d | densidade = %.6f\n', ...
        acc_max, acc_max/FS, ovf, mean(y));
