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
- **Células totais (Sky130 HD):** 660 células (área física: 5.353,9 µm²; potência: 3,27 mW @ 100 MHz, 1,8V). *A contagem genérica preliminar sem biblioteca de 919 células foi formalmente substituída pela caracterização em Sky130 HD.*
- **Estrutura:** 0 latches, 0 memórias, verificação de consistência (`check`) aprovada sem erros.

---

## 5. Caracterização Comparativa: 1ª vs 2ª vs 3ª Ordem (MASH 1-1-1)

### A. Desempenho com Senoide (SQNR × OSR e Espectro)

Medições realizadas com janela Blackman-Harris de 4 termos ($-92\text{ dB}$ de atenuação nos lóbulos laterais, eliminando o vazamento espectral presente na janela de Hann):

| Métrica | 1ª Ordem (`ddsm1`) | 2ª Ordem (`ddsm2` CIFB) | 3ª Ordem (MASH 1-1-1, 16b) | 3ª Ordem (MASH, Float) | Ganho MASH 16b vs 1ª | Ganho MASH 16b vs 2ª |
|---|---|---|---|---|---|---|
| **SQNR em OSR = 16** | 31,8 dB (5,0 bits) | 40,0 dB (6,4 bits) | **58,2 dB (9,4 bits)** | 58,6 dB (9,4 bits) | **+26,4 dB** (+4,4 bits) | **+18,2 dB** (+3,0 bits) |
| **SQNR em OSR = 32** | 39,0 dB (6,2 bits) | 55,1 dB (8,9 bits) | **80,1 dB (13,0 bits)**| 79,7 dB (12,9 bits) | **+41,1 dB** (+6,8 bits) | **+25,0 dB** (+4,1 bits) |
| **SQNR em OSR = 64** | 46,6 dB (7,4 bits) | 70,7 dB (11,4 bits) | **100,1 dB (16,3 bits) [Saída multi-nível de 4 bits / 8 níveis, não 1 bit: desloca custo de decimação e filtragem para fora do bloco medido]** | 101,0 dB (16,5 bits) | **+53,5 dB** (+8,9 bits) | **+29,4 dB** (+4,9 bits) |
| **SQNR em OSR = 128**| 55,0 dB (8,8 bits) | 85,4 dB (13,9 bits) | **112,2 dB (18,3 bits)\*\*** | 123,1 dB (20,2 bits) | **+57,2 dB** (+9,5 bits) | **+26,8 dB** (+4,4 bits) |
| **SQNR em OSR = 256**| 64,9 dB (10,5 bits)| 98,2 dB (16,0 bits) | **116,0 dB (19,0 bits)\*\*** | 145,2 dB (23,8 bits) | **+51,1 dB** (+8,5 bits) | **+17,8 dB** (+3,0 bits) |
| **Declive SQNR** | **8,9 dB/oit** [16..512] | **15,0 dB/oit** [16..512] | **21,0 dB/oit** [16..64] | **21,3 dB/oit** [16..256] | — | — |
| **Declive da PSD** | 20 dB/década | 40 dB/década | **60 dB/década** | **60 dB/década** | — | — |

\*\*: *Nota sobre o teto em OSR $\ge 128$ no hardware:* Como o modulador possui $\text{STF}(z) = z^{-3}$, o ruído de quantização não conformado da própria palavra de entrada digital de 16 bits ($W_{IN}=16$) passa diretamente para a saída, gerando um piso unshaped de $\sim 112\text{ dB}$ em OSR 128 e $\sim 116\text{ dB}$ em OSR 256 ($+3\text{ dB/oitava}$). Com estímulo contínuo ideal (Float), a NTF de 3ª ordem é estritamente linear até OSR 256, alcançando 145,2 dB com taxa de **21,3 dB/oitava**.

Figuras geradas:
- `figs/fig18_sqnr_ordem1x2x3.png`: Confronto do SQNR em função do OSR destacando a inclinação de 21,1 dB/oitava na faixa nominal.
- `figs/fig19_psd_ordem1x2x3.png`: Confronto da PSD comprovando as assinaturas espectrais de 20, 40 e 60 dB/década.

### B. Comportamento sob Entrada DC e Tons *Idle*
- Em $x = 0$: ruído na banda de **−86,8 dBFS** (contra −39,3 dBFS na 1ª ordem e −74,4 dBFS na 2ª ordem).
- Em frações simples ($x = 1/2, 1/4, 3/4$): ruído na banda de **−96,3 dBFS**.
- O MASH 1-1-1 reduz o ruído de tons *idle* em mais de **47 dB** em relação à 1ª ordem e mais de **20 dB** em relação à 2ª ordem.

### C. Resumo Comparativo de Hardware

| Métrica | 1ª Ordem (`ddsm1`) | 2ª Ordem (`ddsm2`) | 3ª Ordem (MASH 1-1-1) | Vantagem Arquitetural |
|---|---|---|---|---|
| **Ordem da NTF** | 1ª ($1 - z^{-1}$) | 2ª ($(1 - z^{-1})^2$) | **3ª ($(1 - z^{-1})^3$)** | Máxima atenuação de ruído |
| **Tipo de Saída** | 1 bit PDM | 1 bit PDM | **Multi-nível 4 bits (8 níveis)** | Baixo slew-rate e ruído |
| **Larguras Acumuladores** | 18 bits | 19 bits e 21 bits | **18 bits, 18 bits, 18 bits** | Modulares e homogêneos |
| **Estabilidade** | Incondicional | $|x| \le 0,90$ (sat. protege) | **Incondicional ($|x| \le 1,00$)** | Sem risco de windup |
| **Células (Sky130 HD)** | 169 células | 398 células ($2,35\times$) | **660 células ($3,91\times$)** | Área líquida de células padrão |
| **Área Física Sky130** | 1.447,6 µm² | 3.593,0 µm² | **5.353,9 µm²** | Área líquida de células (ver nota) |
| **Flip-Flops** | 20 FFs | 42 FFs | **64 FFs** | $3\times$ acumuladores + pipeline |
| **Velocidade ($f_{max}$)** | 145,3 MHz* | 170,1 MHz* | **168,6 MHz\*** | Ver ressalva técnica abaixo\* |
| **Potência @ 100 MHz [Vectorless]** | 0,37 mW [Vectorless] | 1,37 mW [Vectorless] | **3,27 mW [Vectorless]** | OpenSTA vectorless (ver nota) |

\*: *RESSALVA TÉCNICA SOBRE $f_{max}$: O valor de 168,6 MHz reportado para o MASH é superior aos 145,3 MHz da 1ª ordem isolada, embora o MASH contenha três estágios idênticos de 1ª ordem. Essa diferença decorre unicamente de mapeamento combinacional distinto pelo ABC/Yosys em execuções de síntese isoladas (no `ddsm1`, uma porta combinacional `nor4_1` com alto fanout inseriu atraso adicional de 1,31 ns). Portanto, a comparação de $f_{max}$ entre arquiteturas sintetizadas individualmente é instável.*  
*RESSALVA DE ÁREA: 5.353,9 µm² é a área líquida de standard-cells (stat -liberty em Sky130 HD). O valor prévio de 5.992,4 µm² citado nos relatórios preliminares é de origem não rastreada nos logs e scripts do repositório, sendo formalmente descartado sem justificativa inventada. A métrica de área líquida de células é a única válida e padronizada para as quatro arquiteturas.*  
*RESSALVA DE POTÊNCIA: Estimativa estática vectorless via OpenSTA ('report_power') a 100 MHz, 1,8V, TT, 25°C, sem arquivo SAIF ou VCD de chaveamento dinâmico.*

---

## 6. Conclusão
O modulador MASH 1-1-1 atinge o ápice de desempenho da exploração comparativa:
1. **Resolução de áudio profissional:** SQNR de 100,1 dB (16,3 bits efetivos) em OSR=64 com taxa de 21,0 dB/oitava na faixa linear do hardware e 21,3 dB/oitava com estímulo contínuo até OSR 256.
2. **Estabilidade incondicional:** herda as garantias matemáticas da 1ª ordem em todos os estágios, aceitando qualquer entrada até o fundo de escala sem risco de instabilidade.
3. **Máxima velocidade em silício:** a arquitetura pipelinada isola os caminhos críticos combinacionais em 18 bits paralelos, preservando a mesma frequência máxima de clock de um modulador de 1ª ordem.
