function grava_vetores(arq, u, y, p4, p5, p6)
% GRAVA_VETORES  Grava vetores de referencia para os testbenches (tb_ddsm1 / tb_ddsm2).
%   grava_vetores(arq, u, y, W_IN, W_ACC, extra)       % 1a ordem legado
%   grava_vetores(arq, u, y, P, extra)                  % via struct de le_params()
%
%   Linha 1: '# W_IN=<W_IN> [W_ACC=<W_ACC> | W_I1=<W_I1> W_I2=<W_I2>] N=<N> <extra>'
%   Demais : '<u decimal com sinal> <y 0/1>', uma por ciclo.
%
%   O testbench RECUSA o arquivo se os parametros do cabecalho diferirem do .vh.
%   Unico lugar do projeto que define este formato.
    fid = fopen(arq, 'w');
    if fid < 0, error('grava_vetores: nao consegui abrir %s', arq); end

    if isstruct(p4)
        P = p4;
        if nargin >= 5, extra = p5; else, extra = ''; end
        if isfield(P, 'W_I1') && isfield(P, 'W_I2')
            fprintf(fid, '# W_IN=%d W_I1=%d W_I2=%d N=%d %s\n', P.W_IN, P.W_I1, P.W_I2, numel(u), extra);
        elseif isfield(P, 'W_E')
            fprintf(fid, '# W_IN=%d W_E=%d N=%d %s\n', P.W_IN, P.W_E, numel(u), extra);
        elseif isfield(P, 'GUARD')
            fprintf(fid, '# W_IN=%d W_ACC=%d N=%d %s\n', P.W_IN, P.W_IN + P.GUARD, numel(u), extra);
        else
            fprintf(fid, '# W_IN=%d N=%d %s\n', P.W_IN, numel(u), extra);
        end
    else
        W_IN = p4; W_ACC = p5;
        if nargin >= 6, extra = p6; else, extra = ''; end
        fprintf(fid, '# W_IN=%d W_ACC=%d N=%d %s\n', W_IN, W_ACC, numel(u), extra);
    end

    fprintf(fid, '%d %d\n', [u(:).'; y(:).']);
    fclose(fid);
end
