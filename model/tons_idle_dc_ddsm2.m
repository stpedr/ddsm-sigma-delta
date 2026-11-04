%% tons_idle_dc_ddsm2.m
%  Tons idle do DDSM de 2a ordem (CIFB) com entrada DC.
%  Executa o mesmo protocolo estrito da 1a ordem (tons_idle_dc.m):
%
%  a) panorama: 200 codigos uniformes entre 0 e 0,95 FS.
%  b) zooms com passo de 4 LSB: +/-400 LSB em torno de 0, 1/4, 1/3 e 1/2, e
%     de 0 a 1024 LSB para dentro da faixa em x = -1 e x = +1.
%  c) fracoes exatas (1/8, 1/4, 1/3, 1/2, 5/8, 2/3, 3/4, 7/8).
%
%  Salva os dados em figs/tons_idle_dc_ddsm2.mat e gera as figuras
%  comparativas de tons idle entre 1a e 2a ordem.

clear; close all;

%% ===============================================================
%  PARAMETROS
%  ===============================================================
P2  = le_params('ddsm2');
FS  = 2^(P2.W_IN - 1);
N   = 2^16;
OSR = 64;
fB  = 1/(2*OSR);

raiz = fullfile(fileparts(mfilename('fullpath')), '..');
dfig = fullfile(raiz, 'figs');
if ~exist(dfig, 'dir'), mkdir(dfig); end

% Modelo de ruido branco:
% 1a ordem: pi^2 / (9 * OSR^3)  -> -53.8 dBFS
% 2a ordem: pi^4 / (15 * OSR^5) -> -82.2 dBFS (considerando k=1)
Pn_teo1 = pi^2 / (9 * OSR^3);
Pn_teo2 = pi^4 / (15 * OSR^5);
dB = @(p) 10*log10(max(p, 1e-30));

fprintf('--- Tons Idle do DDSM de 2a Ordem (CIFB) ---\n');
fprintf('Modelo branco 2a ordem na banda: %.1f dBFS (1a ordem: %.1f dBFS)\n', ...
        dB(Pn_teo2), dB(Pn_teo1));

%% ===============================================================
%  a) PANORAMA: 200 codigos uniformes
%  ===============================================================
M   = 200;
u_g = unique(round(linspace(0, 0.95, M) * FS));
fprintf('\n[1/3] Executando panorama (%d codigos)...\n', numel(u_g));
t0 = tic;
[snr_g, pn_g, ovf_g, em_g, ft_g] = varre_dc_ddsm2(u_g, N, OSR, P2);
fprintf('  concluido em %.1f s\n', toc(t0));
x_g = u_g / FS;

%% ===============================================================
%  b) ZOOMS EM TORNO DAS FRACOES, passo de 4 LSB
%  ===============================================================
c_nome = {'0', '1/4', '1/3', '1/2', '-1', '+1'};
c_val  = [ 0,   1/4,   1/3,   1/2,   -1,    1 ];
u_zoom = { round(0*FS)   + (-400:4:400), ...
           round(FS/4)   + (-400:4:400), ...
           round(FS/3)   + (-400:4:400), ...
           round(FS/2)   + (-400:4:400), ...
           -FS           + (0:4:1024),   ...
           (FS-1)        - (0:4:1024) };
Z      = numel(c_val);

fprintf('\n[2/3] Executando 6 zooms com passo 4 LSB...\n');
zoom = struct();
for c = 1:Z
    t_z = tic;
    u  = u_zoom{c};
    [snr, pn, ovf, em, ft] = varre_dc_ddsm2(u, N, OSR, P2);
    [~, P] = rat((1 + c_val(c)) / 2);
    zoom(c).nome  = c_nome{c};
    zoom(c).u     = u;
    zoom(c).d     = u - c_val(c)*FS;
    zoom(c).snr   = snr;
    zoom(c).pn    = pn;
    zoom(c).ovf   = sum(ovf);
    zoom(c).em    = em;
    zoom(c).f     = ft;
    zoom(c).P     = P;
    zoom(c).w_teo = FS / (OSR * P);
    fprintf('  zoom %4s: %d pontos em %.1f s (ovf = %d)\n', ...
            c_nome{c}, numel(u), toc(t_z), zoom(c).ovf);
end

%% Deteccao de borda em cada lado
for c = 1:Z
    for lado = [-1 1]
        idx = find(sign(zoom(c).d) == lado);
        if numel(idx) < 2
            borda_ruido = NaN; borda_tom = NaN;
            if lado < 0
                zoom(c).borda_ruido_neg = NaN; zoom(c).borda_tom_neg = NaN;
            else
                zoom(c).borda_ruido_pos = NaN; zoom(c).borda_tom_pos = NaN;
            end
            continue;
        end
        [~, o] = sort(abs(zoom(c).d(idx)));
        idx = idx(o);
        dd  = abs(zoom(c).d(idx));
        pd  = dB(zoom(c).pn(idx));
        i = find(pd(1:end-1) - pd(2:end) > 10, 1, 'first');
        if isempty(i), borda_ruido = NaN; else, borda_ruido = (dd(i) + dd(i+1)) / 2; end
        fo = zoom(c).f(idx);
        i  = find(fo > fB, 1, 'first');
        if isempty(i) || i == 1, borda_tom = NaN; else, borda_tom = (dd(i-1) + dd(i)) / 2; end
        if lado < 0
            zoom(c).borda_ruido_neg = borda_ruido; zoom(c).borda_tom_neg = borda_tom;
        else
            zoom(c).borda_ruido_pos = borda_ruido; zoom(c).borda_tom_pos = borda_tom;
        end
    end
end

%% ===============================================================
%  c) FRACOES SIMPLES NO PONTO EXATO
%  ===============================================================
fr_nome = {'1/8', '1/4', '1/3', '1/2', '5/8', '2/3', '3/4', '7/8'};
fr_val  = [ 1/8,   1/4,   1/3,   1/2,   5/8,   2/3,   3/4,   7/8 ];
u_fr    = round(fr_val * FS);
fprintf('\n[3/3] Executando fracoes exatas...\n');
[snr_fr, pn_fr, ovf_fr, em_fr] = varre_dc_ddsm2(u_fr, N, OSR, P2);

%% Salva resultado em .mat
mat_file = fullfile(dfig, 'tons_idle_dc_ddsm2.mat');
save(mat_file, 'u_g', 'x_g', 'snr_g', 'pn_g', 'ovf_g', 'em_g', 'ft_g', ...
               'zoom', 'fr_nome', 'fr_val', 'u_fr', 'snr_fr', 'pn_fr', ...
               'Pn_teo1', 'Pn_teo2', 'P2', 'N', 'OSR', 'FS');
fprintf('\nResultados salvos em %s\n', mat_file);

%% ===============================================================
%  RESUMO NUMERICO
%  ===============================================================
fprintf('\n=======================================================\n');
fprintf('RESUMO DOS TONS IDLE (2a ORDEM vs 1a ORDEM)\n');
fprintf('=======================================================\n');
fprintf('Panorama: mediana de ruido 2a ordem = %.1f dBFS (1a ordem: -70.3 dBFS)\n', ...
        dB(median(pn_g)));
fprintf('          maximo de ruido 2a ordem  = %.1f dBFS\n', dB(max(pn_g)));
fprintf('          max |media(y)-x| = %.2e\n', max(abs(em_g)));

fprintf('\nZooms (passo 4 LSB):\n');
fprintf('  %4s %2s %9s %17s %17s %13s   ovf\n', 'x', 'P', 'w_teo(1a)', ...
        'ruido (-, +)', 'tom (-, +)', 'pico medido');
for c = 1:Z
    zc = zoom(c);
    fprintf('  %4s %2d %9.1f %8.0f %8.0f %8.0f %8.0f %8.1f dBFS   ovf=%d\n', ...
            zc.nome, zc.P, zc.w_teo, zc.borda_ruido_neg, zc.borda_ruido_pos, ...
            zc.borda_tom_neg, zc.borda_tom_pos, dB(max(zc.pn)), zc.ovf);
end

fprintf('\nFracoes exatas na 2a ordem:\n');
for j = 1:numel(fr_val)
    fprintf('  %5s: ruido = %7.1f dBFS | erro media = %+.2e\n', ...
            fr_nome{j}, dB(pn_fr(j)), em_fr(j));
end
