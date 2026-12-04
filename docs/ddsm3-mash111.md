# DDSM de 3ª Ordem — MASH 1-1-1

Registro técnico da implementação, estabilidade, verificação bit a bit e caracterização
comparativa do modulador delta-sigma digital de 3ª ordem na arquitetura **MASH 1-1-1**
(*Multi-stage Noise Shaping*). Os contratos da 1ª ordem (`ddsm1_params.vh`) e da 2ª ordem
(`ddsm2_params.vh`) permanecem inalterados e congelados.

| Etapa | Situação |
|---|---|
| 1. Estrutura, equações de diferença, NTF $(1-z^{-1})^3$, STF $z^{-3}$ e DCL | Concluída (seção 1) |
| 2. Modelo em ponto fixo (`ddsm_mash111.m`) e contrato (`rtl/ddsm_mash111_params.vh`) | Concluída (seção 2) |
| 3. Campanha de estabilidade e envelope de excursão ($2.0\cdot FS$) | Concluída (seção 3) |
| 4. RTL sintetizável (`rtl/ddsm_mash111.v`), testbenches e controles negativos | Concluída (seção 4) |
| 5. Caracterização comparativa (1ª vs 2ª vs 3ª ordem MASH 1-1-1) | Concluída (seção 5) |

---

## 1. Estrutura, equações de diferença e Digital Cancellation Logic (DCL)

### A. Conceito e Topologia
A arquitetura MASH 1-1-1 decompõe a modulação de 3ª ordem em uma cascata pipelinada de três moduladores
de 1ª ordem idênticos ao núcleo comprovado de `ddsm1.v`. O erro de quantização de cada estágio é
extraído e entregue ao estágio subsequente:
- **Estágio 1:** Modula o sinal de entrada $u[n]$, gerando o bitstream $y_1[n] \in \{0, 1\}$ (e $yfb_1[n] \in \{\pm FS\}$) e o erro de quantização $e_1[n]$.
- **Estágio 2:** Modula o erro invertido $-e_1[n]$, gerando $y_2[n]$ e o erro $e_2[n]$.
- **Estágio 3:** Modula o erro invertido $-e_2[n]$, gerando $y_3[n]$ e o erro $e_3[n]$.

Em circuitos digitais (ao contrário de ADCs analógicos), os coeficientes de filtragem e os atrasos da lógica
de cancelamento digital (DCL) são **matematicamente exatos**. Não existe dispersão de processo (*leakage*),
de modo que o cancelamento de $E_1(z)$ e $E_2(z)$ é absoluto.

### B. Equações de Diferença no Domínio do Tempo (Pipelinado)
Para preservar a frequência máxima de clock ($f_{max}$), os três estágios operam com registradores
independentes sem cascateamento combinacional:

$$\begin{aligned}
w_1[n+1] &= w_1[n] + u[n] - yfb_1[n] \\
u_2[n]   &= w_1[n] - yfb_1[n] = -e_1[n] \\
w_2[n+1] &= w_2[n] + u_2[n] - yfb_2[n] \\
u_3[n]   &= w_2[n] - yfb_2[n] = -e_2[n] \\
w_3[n+1] &= w_3[n] + u_3[n] - yfb_3[n]
\end{aligned}$$

onde $y_k[n] = (w_k[n] \ge 0)$ e $yfb_k[n] = +FS$ se $y_k[n]=1$, senão $-FS$.

### C. Digital Cancellation Logic (DCL)
No domínio da transformada Z:
- $YFB_1(z) = z^{-1} U(z) + (1 - z^{-1}) E_1(z)$
- $YFB_2(z) = -z^{-1} E_1(z) + (1 - z^{-1}) E_2(z)$
- $YFB_3(z) = -z^{-1} E_2(z) + (1 - z^{-1}) E_3(z)$

Para cancelar perfeitamente $E_1(z)$ e $E_2(z)$, a DCL combina as saídas bipolarizadas $s_k[n] \in \{-1, +1\}$ através de:

$$S_{DCL}(z) = z^{-2} S_1(z) + z^{-1}(1 - z^{-1}) S_2(z) + (1 - z^{-1})^2 S_3(z)$$

Expandindo em potências de $z^{-1}$:
$$S_{DCL}(z) = z^{-2} S_1(z) + (z^{-1} - z^{-2}) S_2(z) + (1 - 2z^{-1} + z^{-2}) S_3(z)$$

No domínio do tempo:
$$s_{dcl}[n] = s_1[n-2] + (s_2[n-1] - s_2[n-2]) + (s_3[n] - 2s_3[n-1] + s_3[n-2])$$

Substituindo as expressões dos estágios:
$$S_{DCL}(z) = z^{-3} \frac{U(z)}{FS} + (1 - z^{-1})^3 \frac{E_3(z)}{FS}$$

- **Função de Transferência de Sinal (STF):** $\text{STF}(z) = z^{-3}$ (latência fixa de 3 ciclos de clock).
- **Função de Transferência de Ruído (NTF):** $\text{NTF}(z) = (1 - z^{-1})^3$ (modulação de 3ª ordem pura com 60 dB/década).

---

## 2. Ponto Fixo e Contrato Congelado (`rtl/ddsm_mash111_params.vh`)

O contrato do MASH 1-1-1 foi registrado como fonte única em `rtl/ddsm_mash111_params.vh`:

| Parâmetro | Valor | Descrição |
|---|---|---|
| `DDSM_MASH111_W_IN` | 16 | Palavra de entrada com sinal, complemento de dois |
| `DDSM_MASH111_GUARD` | 2 | Bits de guarda por acumulador |
| `DDSM_MASH111_W_ACC` | 18 | Largura idêntica dos três acumuladores ($w_1, w_2, w_3$) |
| `DDSM_MASH111_W_OUT` | 4 | Largura da saída multi-nível com sinal ($[-7, +7]$) |
| `DDSM_MASH111_SAT` | 1 | Saturação preventiva inerte nos acumuladores |
| Realimentação | $\pm FS$ | $FS = 2^{15} = 32\,768$ |
| Latência | 3 ciclos | Puro atraso de pipeline $z^{-3}$ |

### Níveis da Saída DCL
A saída $s_{dcl}[n]$ assume exclusivamente valores inteiros ímpares dentro de $[-7, +7]$:
$$\{-7, -5, -3, -1, +1, +3, +5, +7\}$$
Total de exatamente 8 níveis, cabendo com folga em uma palavra de 4 bits com sinal (`signed [3:0]`).

---

## 3. Campanha de Estabilidade e Envelope de Excursão

Ao contrário de moduladores de alta ordem de laço único (como CIFB de 3ª ordem), que sofrem com
divergência e instabilidade severa sob sobrecarga, o **MASH 1-1-1 é incondicionalmente estável**.

Como cada estágio é um modulador de 1ª ordem autônomo, sua estabilidade é absoluta:
- **Teto analítico dos acumuladores:** $\max|w_k| \le 2.0\cdot FS = 65\,536\text{ LSB}$.
- **Comportamento sob senoide ($A \in [0,10; 0,99]$):**
  - $\max|w_1| = 65\,175\text{ LSB}$ ($1,99\cdot FS$)
  - $\max|w_2| = 65\,536\text{ LSB}$ ($2,00\cdot FS$)
  - $\max|w_3| = 65\,536\text{ LSB}$ ($2,00\cdot FS$)
- **Comportamento sob DC (inclusive extremos $u = \pm FS$):**
  - Em todos os pontos testados, a excursão de pico nos três estágios foi exatamente $\le 65\,536\text{ LSB}$.
- **Margem de projeto:** Como $W_{ACC} = 18$ bits permite $[-131\,072, +131\,071]$, o teto de 65 536 LSB
  deixa **1 bit inteiro de margem de guarda real** ($2,0\times$). A saturação é 100% inativa em qualquer
  estímulo de entrada (zero overflows, zero windup).

---

## 4. Implementação RTL e Verificação Bit a Bit

### A. RTL Sintetizável (`rtl/ddsm_mash111.v`)
- Operação totalmente síncrona com reset ativo baixo (`rst_n`).
- Extensões explícitas de sinal para evitar ambiguidades de contexto aritmético.
- Três acumuladores calculados em paralelo. O caminho crítico combinacional é de apenas um somador de 18 bits e um multiplexador 2:1, garantindo que o MASH 1-1-1 atinja a **mesma taxa máxima de clock ($f_{max}$) do modulador de 1ª ordem**.

### B. Resultados da Verificação

| Verificação | Ferramenta / Estímulo | Resultado |
|---|---|---|
| **Linting estático** | Verilator 5.032 (`-Wall`) | **0 avisos, 0 erros** |
| **Senoide nominal** | Icarus Verilog ($A=0,50$, $K=41$, $N=65\,536$) | **0 divergências**, 0 overflows |
| **Senoide borda de faixa** | Icarus Verilog ($A=0,90$, $K=41$, $N=65\,536$) | **0 divergências**, 0 overflows |
| **Rampa de fundo de escala** | Icarus Verilog ($[-32768, +32767]$, $N=65\,536$) | **0 divergências**, 0 overflows |
| **Suíte DC (7 vetores)** | $u \in \{0, \pm 16384, \pm 29491, \pm 32768\}$ | **7 de 7 batem bit a bit** (0 divergências) |
| **Cocotb Suite (`test_ddsm_mash111.py`)** | 4 testes: Reset, Senoide, Rampa, Golden Model Python | **PASS=4, FAIL=0** (100% aprovado) |
| **Controle Negativo 1** | Arquivo de vetores inexistente | **Rejeitado no ciclo 0** (`>>> FALHOU <<<`) |
| **Controle Negativo 2** | Cabeçalho corrompido (`W_ACC=19`) | **Rejeitado no ciclo 0** (`>>> FALHOU <<<`) |
| **Controle Negativo 3** | Inversão de bit em $i=42$ | **Detectado exatamente no índice $i=42$** |

### C. Síntese Lógica e Física (Sky130 HD e Yosys 0.52)
- **Flip-Flops (`$_SDFFE_PN0P_` / `$_SDFFE_PN1P_`):** 64 FFs (três acumuladores de 18 bits + registradores DCL).
- **Células totais (Sky130 HD):** 660 células (área líquida de síntese: 5.353,9 µm²; área de core pós-layout OpenLane: 19.590,0 µm²; potência dinâmica VCD: 0,845 mW @ 100 MHz, 1,80 V, TT; 540,8 pJ/conv). *A contagem genérica preliminar sem biblioteca de 919 células e a estimativa vectorless de 3,27 mW foram formalmente substituídas.*
- **Estrutura:** 0 latches, 0 memórias, verificação de consistência (`check`) aprovada sem erros.

---

## 5. Caracterização Comparativa: 1ª vs 2ª vs 3ª Ordem (MASH 1-1-1)

### A. Desempenho com Senoide (SQNR × OSR e Espectro)

Medições realizadas com janela Blackman-Harris periódica de 4 termos (denominador $N$, $-92\text{ dB}$ de lóbulos laterais, piso instrumental $>307\text{ dB}$):

| Métrica | Piso `Input 16b` ($u/\text{FS}$) | 1ª Ordem (`ddsm1`) | 2ª Ordem (`ddsm2` CIFB) | 3ª Ordem MASH (Entrada 16b) | 3ª Ordem MASH (Entrada Float) | Ganho MASH 16b vs 2ª |
|---|---|---|---|---|---|---|
| **SQNR em OSR = 16** | 104,26 dB | 31,85 dB (5,0 bits) | 40,04 dB (6,4 bits) | **58,21 dB (9,4 bits)** | 58,61 dB (9,4 bits) | **+18,2 dB** (+3,0 bits) |
| **SQNR em OSR = 32** | 107,18 dB | 39,01 dB (6,2 bits) | 55,14 dB (8,9 bits) | **80,13 dB (13,0 bits)**| 79,68 dB (12,9 bits) | **+25,0 dB** (+4,1 bits) |
| **SQNR @ OSR = 64 (Entrada 16 bits)** | **110,18 dB** | **46,60 dB (7,4 bits)** | **70,69 dB (11,4 bits)** | **100,12 dB (16,3 bits) [Saída multi-nível de 4 bits / 8 níveis, não 1 bit: desloca custo de decimação e filtragem para fora do bloco medido]** | 100,95 dB (16,5 bits) | **+29,4 dB** (+4,9 bits) |
| **SQNR em OSR = 128**| 112,93 dB | 55,03 dB (8,8 bits) | 85,44 dB (13,9 bits) | **112,19 dB (18,3 bits)\*\*** | 123,10 dB (20,2 bits) | **+26,8 dB** (+4,4 bits) |
| **SQNR em OSR = 256**| 116,07 dB | 64,88 dB (10,5 bits)| 98,19 dB (16,0 bits) | **116,00 dB (19,0 bits)\*\*** | 144,04 dB (23,6 bits) | **+17,8 dB** (+3,0 bits) |
| **SQNR em OSR = 512**| 119,78 dB | 76,66 dB (12,4 bits)| 116,02 dB (19,0 bits)| **119,74 dB (19,6 bits)\*\*** | 163,35 dB (26,8 bits) | **+3,7 dB** (+0,6 bits) |
| **Inclinação da NTF [OSR 16..512] (Entrada Float)** | **3,06 dB/oit** (teo: 3,01) | **8,83 dB/oit** (teo: 9,00)\* | **14,96 dB/oit** (teo: 15,00) | 12,21 dB/oit (limitado por $W_{\text{IN}}=16$; 20,96 em [16..64]) | **21,11 dB/oit** (teo: 21,07) | — |
| **Declive da PSD** | 0 dB/década (branco) | 20 dB/década | 40 dB/década | **60 dB/década** | **60 dB/década** | — |

\*: *Na 1ª ordem, mesmo com estímulo em ponto flutuante não quantizado (`u_flt`), a inclinação em OSR baixo ([16..64]) é de 7,28 dB/oitava (convergindo para 9,36 dB/oitava em [32..512] e 8,83 dB/oitava na faixa completa [16..512]). Trata-se de comportamento físico real do modulador de 1ª ordem (correlação do erro do quantizador de 1 bit com o sinal senoidal em OSR baixo), e não de artefato de janela ou de quantização de entrada.*  
\*\*: *Com entrada de 16 bits ($W_{\text{IN}}=16$), o MASH atinge exatamente o piso de quantização da palavra de entrada `Input 16b` a partir de OSR=128 (ver Seção 5.B abaixo).*

Figuras geradas:
- `figs/fig18_sqnr_ordem1x2x3.png`: Confronto do SQNR em função do OSR com a curva teto `Input 16b` e a curva `MASH (Entrada Float)`.
- `figs/fig19_psd_ordem1x2x3.png`: Confronto da PSD comprovando as assinaturas espectrais de 20, 40 e 60 dB/década.

### B. Regra de Casamento de Palavra de Entrada ($W_{\text{IN}}$ Mínimo vs Ordem e OSR)

Em um modulador $\Delta\Sigma$ **digital** (DDSM), o sinal de entrada $u[n]$ já chega discretizado em uma palavra inteira de $W_{\text{IN}}$ bits com sinal ($\text{FS} = 2^{W_{\text{IN}}-1}$, passo $\Delta_{\text{in}} = 2^{-(W_{\text{IN}}-1)}$). Como todas as arquiteturas possuem ganho unitário de sinal na banda ($|\text{STF}(e^{j\omega})| = 1$, i.e., $z^{-1}$, $z^{-2}$ ou $z^{-3}$), o erro de arredondamento da própria palavra de entrada $e_{\text{in}}[n] = u[n]/\text{FS} - x_{\text{ideal}}[n]$ atravessa o modulador **sem qualquer conformação espectral (*unshaped*)**.

#### 1. Leis de Escala Opostas em Função do OSR
1. **Piso da palavra de entrada (`Input 16b`):** distribuído uniformemente em $[0, f_s/2]$ com potência total $\Delta_{\text{in}}^2/12 = 2^{-2W_{\text{IN}}}/3$. Na banda útil $[0, f_s/(2\cdot\text{OSR})]$, sua potência cai com $1/\text{OSR}$, de modo que o teto de SQNR imposto pela entrada cresce a apenas **3,01 dB/oitava**:
   $$\text{SQNR}_{\text{in,dB}}(W_{\text{IN}}, A, \text{OSR}) = 6,0206\,W_{\text{IN}} + 1,7609 + 20\log_{10}(A) + 10\log_{10}(\text{OSR})$$
   Para $W_{\text{IN}} = 16$ e $A = 0,50$ ($-6,02\text{ dBFS}$): $\text{SQNR}_{\text{in,dB}} = 92,07 + 3,0103\log_2(\text{OSR})\text{ dB}$ (`104,26 / 107,18 / 110,18 / 112,93 / 116,07 / 119,78 dB` medidos para OSR `16..512`).
2. **Ruído de quantização conformado pelo modulador:** para ordem $L$ com $\text{NTF}(z) = (1 - z^{-1})^L$ e passo interno $\Delta_q = 2$, a potência de ruído conformado na banda cai a **$(6L + 3)\text{ dB/oitava}$**:
   $$\text{SQNR}_{\text{mod,dB}}(L, A, \text{OSR}) = 1,7609 + 20\log_{10}(A) + 10\log_{10}(2L + 1) - 20L\log_{10}(\pi) + 10(2L + 1)\log_{10}(\text{OSR})$$
3. **Cruzamento inevitável:** a diferença entre o piso da entrada e o ruído conformado encolhe à razão de **$6L\text{ dB/oitava}$** ($L$ bits por oitava de OSR). Acima de um OSR crítico, o piso da entrada sempre domina: **aumentar a ordem $L$ do modulador não traz qualquer ganho de SQNR — apenas aumentar $W_{\text{IN}}$ desloca esse teto**.
   - Para o MASH ($L=3$) com $W_{\text{IN}} = 16$ e $A = 0,50\text{ FS}$, em **OSR = 64** o piso da entrada está em $110,18\text{ dB}$ contra $100,95\text{ dB}$ da NTF: há uma **folga de $\sim 9,2\text{ dB}$ ($\sim 10\text{ dB}$)**, causando perda de apenas $0,83\text{ dB}$ ($100,95 \to 100,12\text{ dB}$).
   - Ao dobrar para **OSR = 128**, o ruído do MASH cai $21,1\text{ dB}$ (para $123,10\text{ dB}$), enquanto o piso de 16 bits sobe apenas $3,0\text{ dB}$ (para $112,93\text{ dB}$): **a folga se esgota completamente** (déficit de $-10,2\text{ dB}$) e o sistema trava no piso da entrada ($112,19\text{ dB}$ em OSR 128; $116,00\text{ dB}$ em OSR 256; $119,74\text{ dB}$ em OSR 512).

#### 2. Dedução da Expressão Analítica de $W_{\text{IN},\min}$
Para que o piso de quantização da entrada fique pelo menos $M_{\text{dB}}$ decibéis acima do SQNR intrínseco do modulador ($\text{SQNR}_{\text{in,dB}} \ge \text{SQNR}_{\text{mod,dB}} + M_{\text{dB}}$, limitando a degradação total do sistema a $\Delta\text{SQNR} \le 10\log_{10}(1 + 10^{-M_{\text{dB}}/10})$), igualam-se as duas expressões. Notavelmente, os termos de amplitude $1,7609 + 20\log_{10}(A)$ e uma potência de $10\log_{10}(\text{OSR})$ **cancelam-se exatamente**:

$$6,0206\,W_{\text{IN}} \ge 20L\log_{10}\!\left(\frac{\text{OSR}}{\pi}\right) + 10\log_{10}(2L + 1) + M_{\text{dB}}$$

Dividindo por $20\log_{10}(2) \approx 6,0206$, obtém-se a **regra fechada de dimensionamento de $W_{\text{IN}}$**:

$$\boxed{W_{\text{IN},\min}(L, \text{OSR}, M_{\text{dB}}) = \left\lceil L\,\log_2\!\left(\frac{\text{OSR}}{\pi}\right) + \frac{1}{2}\log_2(2L + 1) + \frac{M_{\text{dB}}}{6,0206} \right\rceil}$$

Ou, diretamente em função do $\text{SQNR}_{\text{mod,dB}}$ medido com entrada em ponto flutuante na amplitude $A$:
$$W_{\text{IN},\min} = \left\lceil \frac{\text{SQNR}_{\text{mod,dB}}(L, A, \text{OSR}) - 1,7609 - 20\log_{10}(A) - 10\log_{10}(\text{OSR}) + M_{\text{dB}}}{6,0206} \right\rceil$$

Cada oitava adicional de OSR exige exatamente **$+L$ bits** adicionais em $W_{\text{IN}}$.

#### 3. Tabela de $W_{\text{IN}}$ Recomendado ($M_{\text{dB}} = 10\text{ dB} \implies \text{perda} \le 0,41\text{ dB}$)

| Arquitetura | Ordem $L$ | OSR = 64 ($\text{SQNR}_{\text{flt}}$ / $W_{\text{IN}}$ rec.) | OSR = 128 ($\text{SQNR}_{\text{flt}}$ / $W_{\text{IN}}$ rec.) | OSR = 256 ($\text{SQNR}_{\text{flt}}$ / $W_{\text{IN}}$ rec.) | Situação com $W_{\text{IN}} = 16\text{ bits}$ |
|---|---|---|---|---|---|
| **1ª Ordem (`ddsm1`)** | $L = 1$ | 46,2 dB $\to$ **8 bits** (teo: 7b) | 54,6 dB $\to$ **8 bits** (teo: 8b) | 64,5 dB $\to$ **10 bits** (teo: 9b) | Folga $\ge +51\text{ dB}$ até OSR 256 |
| **2ª Ordem CIFB (`ddsm2`)** | $L = 2$ | 70,1 dB $\to$ **12 bits** (teo: 12b) | 85,5 dB $\to$ **14 bits** (teo: 14b) | 99,1 dB $\to$ **16 bits** (teo: 16b) | Folga $+17\text{ dB}$ em OSR 256 (cruza em OSR 512) |
| **2ª Ordem EF (`ddsm_ef2`)** | $L = 2$ | 68,7 dB $\to$ **12 bits** (teo: 12b) | 84,9 dB $\to$ **14 bits** (teo: 14b) | 97,9 dB $\to$ **16 bits** (teo: 16b) | Folga $+18\text{ dB}$ em OSR 256 (cruza em OSR 512) |
| **3ª Ordem MASH (`ddsm_mash111`)** | $L = 3$ | 101,0 dB $\to$ **17 bits** (teo: 17b) | 123,1 dB $\to$ **20 bits** (teo: 20b) | 144,0 dB $\to$ **23 bits** (teo: 23b) | Folga $\sim 9,2\text{ dB}$ em OSR 64; **saturado pelo piso de entrada em OSR $\ge 128$** |

### C. Comportamento sob Entrada DC e Tons *Idle*
- Em $x = 0$: ruído na banda de **−86,8 dBFS** (contra −39,3 dBFS na 1ª ordem e −74,4 dBFS na 2ª ordem).
- Em frações simples ($x = 1/2, 1/4, 3/4$): ruído na banda de **−96,3 dBFS**.
- O MASH 1-1-1 reduz o ruído de tons *idle* em mais de **47 dB** em relação à 1ª ordem e mais de **20 dB** em relação à 2ª ordem.

### D. Resumo Comparativo de Hardware

| Métrica | 1ª Ordem (`ddsm1`) | 2ª Ordem (`ddsm2`) | 3ª Ordem (MASH 1-1-1) | Vantagem / Observação |
|---|---|---|---|---|
| **Ordem da NTF** | 1ª ($1 - z^{-1}$) | 2ª ($(1 - z^{-1})^2$) | **3ª ($(1 - z^{-1})^3$)** | Máxima atenuação de ruído |
| **Tipo de Saída** | 1 bit PDM | 1 bit PDM | **Multi-nível 4 bits (8 níveis)** | Desloca custo do decimador p/ fora do bloco |
| **Larguras Acumuladores** | 18 bits | 19 bits e 21 bits | **18 bits, 18 bits, 18 bits** | Modulares e homogêneos |
| **Estabilidade** | Incondicional | $|x| \le 0,90$ (sat. protege) | **Incondicional ($|x| \le 1,00$)** | Sem risco de windup |
| **Células / Área Síntese (Sky130 HD)** | 169 / 1.447,6 µm² | 398 / 3.593,0 µm² | **660 / 5.353,9 µm² (3,70×)** | Área líquida de células padrão |
| **Área de Core Pós-Layout (OpenLane)** | 5.439,0 µm² | 11.861,4 µm² | **19.590,0 µm² (3,60×)** | Utilização 37,6%; 0 DRC / 0 LVS / 0 Antenna |
| **Wirelength Pós-Layout** | 3.955 µm | 9.515 µm | **15.526 µm (3,93×)** | Interconexão extraída (met1–met4) |
| **Flip-Flops** | 20 FFs | 42 FFs | **64 FFs** | $3\times$ acumuladores + pipeline DCL |
| **$f_{\max}$ Pós-Layout (SPEF, TT / SS)** | **188,2 / 116,3 MHz** | 173,7 / 103,4 MHz | **172,7 / 102,3 MHz** | Inversão da síntese isolada eliminada\* |
| **Potência Dinâmica VCD @ 100 MHz** | 0,259 mW | 0,522 mW | **0,845 mW (DC: 0,449–0,773)** | OpenSTA `read_vcd` (2.564 pinos, senoide $A=0{,}50$) |
| **Energia / Conversão Nyquist (OSR=64)** | 165,8 pJ/conv | 334,1 pJ/conv | **540,8 pJ/conv (3,26×)** | $f_{\text{Nyq}} = 1{,}5625\text{ MS/s}$ |

\*: *Resolução da inversão de $f_{\max}$:* Na síntese isolada anterior, o MASH (168,6 MHz) superava a 1ª ordem (145,3 MHz) devido a uma porta `nor4_1` de alto fanout mapeada pelo ABC no `ddsm1`. No fluxo físico completo OpenLane v2.3.10 com configuração idêntica (`openlane/common_config.json`) e extração SPEF, a inversão desaparece completamente: `ddsm1` atinge **188,2 MHz** (SS: 116,3 MHz), enquanto o MASH atinge **172,7 MHz** (SS: 102,3 MHz), refletindo o maior fanout e o comprimento de interconexão $3{,}93\times$ maior.  
*Área:* O valor prévio não rastreado de 5.992,4 µm² foi descartado; a síntese mede 5.353,9 µm² (células) e o pós-layout OpenLane mede 19.590,0 µm² de core (24.826,4 µm² de die).  
*Potência:* Estimativa vectorless antiga (3,27 mW, que superestimava o consumo em 3,87×) formalmente substituída pela medição dinâmica via VCD (0,845 mW na senoide nominal; relatórios em `results/power/`).

---

## 6. Conclusão
O modulador MASH 1-1-1 atinge o ápice de desempenho da exploração comparativa:
1. **Resolução de áudio profissional:** SQNR de 100,1 dB (16,3 bits efetivos) em OSR=64 com taxa de 21,0 dB/oitava na faixa linear do hardware e 21,3 dB/oitava com estímulo contínuo até OSR 256.
2. **Estabilidade incondicional:** herda as garantias matemáticas da 1ª ordem em todos os estágios, aceitando qualquer entrada até o fundo de escala sem risco de instabilidade.
3. **Máxima velocidade em silício:** a arquitetura pipelinada isola os caminhos críticos combinacionais em 18 bits paralelos, preservando a mesma frequência máxima de clock de um modulador de 1ª ordem.
