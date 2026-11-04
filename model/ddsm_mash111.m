function [s_dcl, y1, y2, y3, acc_max] = ddsm_mash111(u, FS, ACC_MIN, ACC_MAX)
% DDSM_MASH111  Modulador Delta-Sigma Digital MASH 1-1-1 de 3a ordem pipelinado.
%
%   Entrada:
%     u       : vetor de entrada de 16 bits com sinal ([-FS, +FS-1])
%     FS      : fundo de escala (2^(W_IN-1) = 32768)
%     ACC_MIN : limite inferior dos acumuladores (-2^(W_ACC-1) = -131072)
%     ACC_MAX : limite superior dos acumuladores (2^(W_ACC-1)-1 = 131071)
%
%   Saídas:
%     s_dcl   : saída multi-nível da Digital Cancellation Logic em [-7, +7] (inteiros ímpares)
%     y1,y2,y3: saídas de 1 bit {0,1} de cada estágio individual
%     acc_max : vetor de picos [max|acc1|, max|acc2|, max|acc3|]
%
%   Arquitetura:
%     Três moduladores de 1a ordem idênticos em cascata pipelinada, cada um
%     com acumulador de W_ACC bits (18 bits).
%     STF(z) = z^-3
%     NTF(z) = (1 - z^-1)^3 (declive de 60 dB/década e 21 dB/oitava)
%     Estabilidade incondicional garantida pela 1a ordem em todos os estágios.
%
%   Digital Cancellation Logic (DCL):
%     S_DCL(z) = z^-2 * S1(z) + z^-1 * (1 - z^-1) * S2(z) + (1 - z^-1)^2 * S3(z)
%     onde Sk(z) in {-1, +1} = 2*yk - 1.

    N = numel(u);
    y1 = zeros(1, N);
    y2 = zeros(1, N);
    y3 = zeros(1, N);
    
    yfb1_r = -FS;
    yfb2_r = -FS;
    yfb3_r = -FS;
    
    acc1 = 0;
    acc2 = 0;
    acc3 = 0;
    
    max_acc1 = 0;
    max_acc2 = 0;
    max_acc3 = 0;
    
    s1 = zeros(1, N);
    s2 = zeros(1, N);
    s3 = zeros(1, N);
    
    for i = 1:N
        % Amostra de entrada externa para Estágio 1
        din1 = u(i);
        
        % Entradas para Estágios 2 e 3 geradas a partir dos registradores do ciclo anterior:
        % u2[n] = -e1[n] = acc1[n] - yfb1[n]
        % u3[n] = -e2[n] = acc2[n] - yfb2[n]
        din2 = acc1 - yfb1_r;
        din3 = acc2 - yfb2_r;
        
        % --- Próximos estados dos acumuladores (combinacional) ---
        acc1_nxt = acc1 + din1 - yfb1_r;
        if acc1_nxt > ACC_MAX, acc1_nxt = ACC_MAX;
        elseif acc1_nxt < ACC_MIN, acc1_nxt = ACC_MIN; end
        
        acc2_nxt = acc2 + din2 - yfb2_r;
        if acc2_nxt > ACC_MAX, acc2_nxt = ACC_MAX;
        elseif acc2_nxt < ACC_MIN, acc2_nxt = ACC_MIN; end
        
        acc3_nxt = acc3 + din3 - yfb3_r;
        if acc3_nxt > ACC_MAX, acc3_nxt = ACC_MAX;
        elseif acc3_nxt < ACC_MIN, acc3_nxt = ACC_MIN; end
        
        % --- Atualização dos registradores (borda síncrona de clock) ---
        acc1 = acc1_nxt;
        y1_bit = double(acc1 >= 0);
        if y1_bit == 1, yfb1_r = FS; else, yfb1_r = -FS; end
        
        acc2 = acc2_nxt;
        y2_bit = double(acc2 >= 0);
        if y2_bit == 1, yfb2_r = FS; else, yfb2_r = -FS; end
        
        acc3 = acc3_nxt;
        y3_bit = double(acc3 >= 0);
        if y3_bit == 1, yfb3_r = FS; else, yfb3_r = -FS; end
        
        y1(i) = y1_bit;
        y2(i) = y2_bit;
        y3(i) = y3_bit;
        
        s1(i) = 2*y1_bit - 1; % {-1, +1}
        s2(i) = 2*y2_bit - 1;
        s3(i) = 2*y3_bit - 1;
        
        max_acc1 = max(max_acc1, abs(acc1));
        max_acc2 = max(max_acc2, abs(acc2));
        max_acc3 = max(max_acc3, abs(acc3));
    end
    
    acc_max = [max_acc1, max_acc2, max_acc3];
    
    % --- Digital Cancellation Logic (DCL) ---
    % S_DCL(z) = z^-2 * S1(z) + (z^-1 - z^-2) * S2(z) + (1 - 2*z^-1 + z^-2) * S3(z)
    % Condicoes iniciais no reset síncrono: sk(-1) = -1, sk(0) = -1
    s1_ext = [-1, -1, s1];
    s2_ext = [-1, -1, s2];
    s3_ext = [-1, -1, s3];
    s_dcl = zeros(1, N);
    for i = 1:N
        idx = i + 2;
        term1 = s1_ext(idx-2);
        term2 = s2_ext(idx-1) - s2_ext(idx-2);
        term3 = s3_ext(idx) - 2*s3_ext(idx-1) + s3_ext(idx-2);
        s_dcl(i) = term1 + term2 + term3;
    end
end
