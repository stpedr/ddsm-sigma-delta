%% gera_vetores_ddsm2.m
% Gera todos os vetores de teste para o testbench do DDSM de 2a ordem (tb_ddsm2.v).

clear; close all;

P   = le_params('ddsm2');
FS  = 2^(P.W_IN - 1);
N   = 2^16;
OSR = 64;
K   = 41;
umax = floor(P.FAIXA_PERMIL / 1000 * FS);

dsim = fullfile(fileparts(mfilename('fullpath')), '..', 'sim');

%% 1. Senoide de referencia A = 0,50 (vetores_ddsm2.txt)
n  = 0:N-1;
u_sen = max(min(round(0.5 * FS * sin(2*pi*K*n/N)), FS-1), -FS);
[y_sen, ~, al_sen] = ddsm2(u_sen, P);
arq_sen = fullfile(dsim, 'vetores_ddsm2.txt');
grava_vetores(arq_sen, u_sen, y_sen, P, sprintf('OSR=%d A=0.50 K=%d', OSR, K));
fprintf('Gravado: %s (N=%d, ovf=%d)\n', arq_sen, N, al_sen.n1 + al_sen.n2);

%% 2. Senoide no topo da faixa A = 0,90
u_sen09 = max(min(round(0.9 * FS * sin(2*pi*K*n/N)), FS-1), -FS);
[y_sen09, ~, al_sen09] = ddsm2(u_sen09, P);
arq_sen09 = fullfile(dsim, 'vetores_ddsm2_a09.txt');
grava_vetores(arq_sen09, u_sen09, y_sen09, P, sprintf('OSR=%d A=0.90 K=%d', OSR, K));
fprintf('Gravado: %s (N=%d, ovf=%d)\n', arq_sen09, N, al_sen09.n1 + al_sen09.n2);

%% 3. Vetores DC na faixa
dcs = [0, 16384, -16384, umax, -umax];
for v = dcs
    u_dc = v * ones(1, N);
    [y_dc, ~, al_dc] = ddsm2(u_dc, P);
    if v < 0
        nome = sprintf('vetores_ddsm2_dc_m%05d.txt', abs(v));
    else
        nome = sprintf('vetores_ddsm2_dc_%05d.txt', v);
    end
    arq_dc = fullfile(dsim, nome);
    grava_vetores(arq_dc, u_dc, y_dc, P, sprintf('DC=%d', v));
    fprintf('Gravado: %s (N=%d, ovf=%d)\n', arq_dc, N, al_dc.n1 + al_dc.n2);
end

%% 4. Vetores DC fora da faixa (saturacao ativa)
dcs_fora = [-FS, FS-1];
for v = dcs_fora
    u_dc = v * ones(1, N);
    [y_dc, ~, al_dc] = ddsm2(u_dc, P);
    if v < 0
        nome = sprintf('vetores_ddsm2_dc_m%05d.txt', abs(v));
    else
        nome = sprintf('vetores_ddsm2_dc_%05d.txt', v);
    end
    arq_dc = fullfile(dsim, nome);
    grava_vetores(arq_dc, u_dc, y_dc, P, sprintf('DC=%d (saturado)', v));
    fprintf('Gravado: %s (N=%d, ovf=%d)\n', arq_dc, N, al_dc.n1 + al_dc.n2);
end

%% 5. Rampa na faixa (-umax a +umax)
u_rmp = round(linspace(-umax, umax, N));
[y_rmp, ~, al_rmp] = ddsm2(u_rmp, P);
arq_rmp = fullfile(dsim, 'vetores_ddsm2_rampa.txt');
grava_vetores(arq_rmp, u_rmp, y_rmp, P, sprintf('Rampa +/- %d', umax));
fprintf('Gravado: %s (N=%d, ovf=%d)\n', arq_rmp, N, al_rmp.n1 + al_rmp.n2);

fprintf('=== Todos os vetores da 2a ordem gerados com sucesso ===\n');
