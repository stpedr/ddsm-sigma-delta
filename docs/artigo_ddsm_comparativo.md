# Caracterização Comparativa de Quatro Arquiteturas de Moduladores Sigma-Delta Digitais (DDSM) em PDK Aberto Sky130

**Resumo —** Este artigo apresenta o projeto em ponto fixo, a verificação bit a bit e a caracterização física comparativa completa — da modelagem matemática ao layout pós-roteamento (RTL-to-GDSII) — de quatro arquiteturas clássicas de moduladores Sigma-Delta puramente digitais (DDSM) em tecnologia aberta SkyWater 130 nm (`sky130_fd_sc_hd`): 1ª ordem (`ddsm1`), 2ª ordem CIFB de Boser-Wooley (`ddsm2`), 2ª ordem *Error-Feedback* (`ddsm_ef2`) e 3ª ordem MASH 1-1-1 pipelinada (`ddsm_mash111`). Todas as quatro arquiteturas foram avaliadas sob contratos congelados de entrada digital de 16 bits, estímulos rigorosamente idênticos, janelamento espectral livre de vazamento (Blackman-Harris periódica de 4 termos), extração de potência dinâmica pós-síntese com 100% dos pinos anotados via VCD no OpenSTA e fluxo físico padronizado no OpenLane v2.3.10 (meta de 100 MHz, 0 violações de DRC, LVS e Antenna). Os resultados demonstram: (i) uma lei fechada de casamento da palavra de entrada ($W_{\text{IN},\min}$) que explica a saturação do MASH 1-1-1 em $\text{OSR} \ge 128$ pelo piso não conformado da palavra digital de 16 bits (`Input 16b`, $+3{,}06\text{ dB/oit}$); (ii) a superioridade arquitetural da 2ª ordem Error-Feedback sobre a CIFB em área de core pós-layout ($-5{,}0\%$), comprimento de fio ($-15{,}1\%$), potência dinâmica real ($-3{,}3\%$ a $-20{,}6\%$) e recuperação instantânea pós-sobrecarga (1 ciclo vs. 25 ciclos), ao custo de maior profundidade combinacional ($157{,}7$ vs. $173{,}7\text{ MHz}$); e (iii) a eliminação pós-layout da inversão de $f_{\max}$ observada na síntese isolada, recolocando a 1ª ordem como a arquitetura mais rápida ($188{,}2\text{ MHz}$ TT / $116{,}3\text{ MHz}$ SS). Discute-se ainda como trabalho futuro o impacto do filtro de decimação multi-bit exigido pela saída de 4 bits (8 níveis) do MASH 1-1-1, cujo custo reside fora do bloco modulador medido.

**Palavras-chave:** Modulador Sigma-Delta Digital (DDSM), Noise Shaping, Error-Feedback, CIFB, MASH 1-1-1, Sky130, OpenLane, Potência Dinâmica VCD.

---

## 1. Introdução

Moduladores Sigma-Delta Digitais (*Digital Delta-Sigma Modulators*, DDSM) convertem palavras digitais de alta resolução ($W_{\text{IN}}$ bits) em fluxos de saída de baixa resolução (tipicamente 1 bit PDM ou poucos bits multi-nível) a uma taxa de sobreamostragem ($\text{OSR} = f_s / (2 f_B)$), empurrando o ruído de quantização para fora da banda útil por meio de uma Função de Transferência de Ruído (*Noise Transfer Function*, NTF) passa-altas. Diferentemente de ADCs $\Delta\Sigma$ de sinais mistos, o DDSM é um circuito puramente síncrono e sintetizável, imune a descasamento analógico de capacitores e ganhos, encontrando aplicação em DACs digitais, sintetizadores fracionários (*Fractional-N PLLs*) e acionamento digital de precisão.

Embora a literatura apresente isoladamente as propriedades teóricas de cada topologia, comparações diretas em silício que mantenham **estritamente congelados** o contrato de entrada, os estímulos espectrais, a atividade de chaveamento na medição de potência e a configuração física de posicionamento e roteamento (PnR) são raras — especialmente em fluxos de código aberto. Além disso, métricas preliminares obtidas por síntese genérica sem biblioteca ou estimativas estáticas *vectorless* frequentemente distorcem a ordenação real entre arquiteturas.

Este trabalho consolida a implementação em Verilog sintetizável e a caracterização comparativa completa de quatro arquiteturas DDSM na biblioteca padrão `sky130_fd_sc_hd` (130 nm, 1,80 V), com fonte única de verdade em [`results/caracterizacao.yml`](file:///c:/Users/pedro/ufam/CI/Repo%20CI%20Inovador/ddsm-sigma-delta/ddsm-sigma-delta/results/caracterizacao.yml):
1. **1ª Ordem (`ddsm1`):** linha de base de estabilidade incondicional e custo mínimo;
2. **2ª Ordem CIFB (`ddsm2`):** forma inteira da estrutura *Cascade of Integrators with Distributed Feedback* (Boser-Wooley);
3. **2ª Ordem Error-Feedback (`ddsm_ef2`):** malha FIR puramente sobre o erro de quantização, com coeficientes exatos potências de 2;
4. **3ª Ordem MASH 1-1-1 (`ddsm_mash111`):** cascata pipelinada de três estágios de 1ª ordem com *Digital Cancellation Logic* (DCL) e saída multi-nível de 4 bits.

---

## 2. Arquiteturas, Modelo Matemático e Regra de Casamento de $W_{\text{IN}}$

### 2.1 Equações de Diferença e Funções de Transferência

Todas as quatro arquiteturas compartilham o mesmo contrato de entrada: palavra inteira de $W_{\text{IN}} = 16$ bits em complemento de dois ($u[n] \in [-\text{FS}, +\text{FS}-1]$, com $\text{FS} = 2^{15} = 32.768$), realimentação exata em $\pm\text{FS}$, reset síncrono ativo baixo e saturação preventiva nos registradores internos (nunca *wrap-around*).

1. **1ª Ordem (`ddsm1`, `rtl/ddsm1.v`):** acumulador de $W_{\text{ACC}} = 18$ bits ($2$ bits de guarda):
   $$w[n+1] = \text{sat}_{18}\!\big(w[n] + u[n] - y_{fb}[n]\big), \qquad y[n] = (w[n] \ge 0)$$
   $$\text{STF}(z) = z^{-1}, \qquad \text{NTF}(z) = 1 - z^{-1} \quad (20\text{ dB/década}, \; 9{,}0\text{ dB/oitava}).$$

2. **2ª Ordem CIFB (`ddsm2`, `rtl/ddsm2.v`):** equivalente exata bit a bit à forma clássica de Boser-Wooley com ganhos $0{,}5$, escrita em coeficientes inteiros $(B_1, A_1, C_1, A_2) = (1, 1, 1, 2)$ para eliminar truncamento fracionário, com larguras $W_{I1} = 19$ bits ($\pm 8\,\text{FS}$) e $W_{I2} = 21$ bits ($\pm 32\,\text{FS}$):
   $$w_1[n+1] = \text{sat}_{19}\!\big(w_1[n] + u[n] - y_{fb}[n]\big), \qquad w_2[n+1] = \text{sat}_{21}\!\big(w_2[n] + w_1[n] - 2\,y_{fb}[n]\big)$$
   $$\text{STF}(z) = z^{-2}, \qquad \text{NTF}(z) = (1 - z^{-1})^2 \quad (40\text{ dB/década}, \; 15{,}0\text{ dB/oitava}).$$

3. **2ª Ordem Error-Feedback (`ddsm_ef2`, `rtl/ddsm_ef2.v`):** quantiza a entrada somada a um filtro FIR de erro $H_e(z) = 2z^{-1} - z^{-2}$ (coeficientes potências de 2 implementados por deslocamento de fios) com registradores de erro de $W_E = 21$ bits ($\pm 32\,\text{FS}$):
   $$v[n] = u[n] - 2\,e[n-1] + e[n-2], \qquad y[n] = (v[n] \ge 0), \qquad e[n] = \text{sat}_{21}\!\big(y_{fb}[n] - v[n]\big)$$
   $$\text{STF}(z) = z^{-1}, \qquad \text{NTF}(z) = 1 - H_e(z) = (1 - z^{-1})^2 \quad (40\text{ dB/década}, \; 15{,}0\text{ dB/oitava}).$$

4. **3ª Ordem MASH 1-1-1 (`ddsm_mash111`, `rtl/ddsm_mash111.v`):** cascata pipelinada de três estágios idênticos de 1ª ordem ($W_{\text{ACC}} = 18$ bits cada), onde o estágio $k+1$ modula o erro de quantização invertido $-e_k[n] = w_k[n] - y_{fb,k}[n]$ do estágio anterior. A DCL combina as saídas bipolares $s_k[n] \in \{-1, +1\}$ de forma matematicamente exata (sem *leakage* analógico):
   $$S_{\text{DCL}}(z) = z^{-2} S_1(z) + z^{-1}(1 - z^{-1}) S_2(z) + (1 - z^{-1})^2 S_3(z) = z^{-3}\frac{U(z)}{\text{FS}} + (1 - z^{-1})^3 \frac{E_3(z)}{\text{FS}}$$
   $$\text{STF}(z) = z^{-3}, \qquad \text{NTF}(z) = (1 - z^{-1})^3 \quad (60\text{ dB/década}, \; 21{,}07\text{ dB/oitava}).$$
   A saída combinada $s_{\text{dcl}}[n]$ assume exclusivamente os 8 níveis ímpares $\{-7, -5, -3, -1, +1, +3, +5, +7\}$, representados em 4 bits com sinal (`signed [3:0]`).

### 2.2 Regra de Casamento da Palavra de Entrada ($W_{\text{IN},\min}$)

Um resultado central desta caracterização diz respeito ao acoplamento entre a largura da palavra digital de entrada $W_{\text{IN}}$ e a ordem $L$ do modulador. Como todas as quatro arquiteturas apresentam ganho unitário de sinal na banda ($|\text{STF}(e^{j\omega})| = 1$), o erro de arredondamento inerente à discretização de $u[n]$ em $W_{\text{IN}}$ bits atravessa o modulador **sem qualquer conformação espectral (*unshaped*)**.

Enquanto a potência do ruído conformado pelo modulador cai na banda útil à taxa de **$(6L + 3)\text{ dB/oitava}$**, a potência do ruído branco da entrada cai apenas com $1/\text{OSR}$, impondo um teto de SQNR (`Input 16b`) que cresce a apenas **$3{,}01\text{ dB/oitava}$**:
$$\text{SQNR}_{\text{in,dB}}(W_{\text{IN}}, A, \text{OSR}) = 6{,}0206\,W_{\text{IN}} + 1{,}7609 + 20\log_{10}(A) + 10\log_{10}(\text{OSR})$$
$$\text{SQNR}_{\text{mod,dB}}(L, A, \text{OSR}) = 1{,}7609 + 20\log_{10}(A) + 10\log_{10}(2L + 1) - 20L\log_{10}(\pi) + 10(2L + 1)\log_{10}(\text{OSR})$$

A folga entre o teto da entrada e a curva da NTF encolhe à razão de **$6L\text{ dB/oitava}$** ($L$ bits perdidos de margem por oitava de OSR). Acima de um OSR crítico, o piso da entrada domina inevitavelmente e elevar a ordem $L$ não traz qualquer ganho — apenas aumentar $W_{\text{IN}}$ remove o gargalo. Exigindo uma margem mínima $M_{\text{dB}}$ ($\text{SQNR}_{\text{in,dB}} \ge \text{SQNR}_{\text{mod,dB}} + M_{\text{dB}}$, o que limita a degradação do sistema a $\Delta\text{SQNR} \le 10\log_{10}(1 + 10^{-M_{\text{dB}}/10})$), os termos de amplitude $1{,}7609 + 20\log_{10}(A)$ cancelam-se exatamente e obtém-se a expressão fechada:

$$W_{\text{IN},\min}(L, \text{OSR}, M_{\text{dB}}) = \left\lceil L\,\log_2\!\left(\frac{\text{OSR}}{\pi}\right) + \frac{1}{2}\log_2(2L + 1) + \frac{M_{\text{dB}}}{6{,}0206} \right\rceil$$

A Tabela 1 apresenta o $W_{\text{IN}}$ recomendado para margem $M_{\text{dB}} = 10\text{ dB}$ (perda $\le 0{,}41\text{ dB}$), confrontando o modelo analítico com os valores simulados em ponto flutuante ($A = 0{,}50\text{ FS}$).

**Tabela 1 — Casamento de $W_{\text{IN}}$ mínimo recomendado ($M_{\text{dB}} = 10\text{ dB}$) vs. ordem $L$ e OSR.**

| Arquitetura | Ordem $L$ | OSR = 64 ($\text{SQNR}_{\text{flt}}$ / $W_{\text{IN}}$) | OSR = 128 ($\text{SQNR}_{\text{flt}}$ / $W_{\text{IN}}$) | OSR = 256 ($\text{SQNR}_{\text{flt}}$ / $W_{\text{IN}}$) | Diagnóstico com $W_{\text{IN}} = 16\text{ bits}$ |
|---|:---:|:---:|:---:|:---:|---|
| `ddsm1` | 1 | 46,2 dB / **8 b** | 54,6 dB / **8 b** | 64,5 dB / **10 b** | Folga $\ge +51\text{ dB}$ até OSR 256 |
| `ddsm2` (CIFB) | 2 | 70,1 dB / **12 b** | 85,5 dB / **14 b** | 99,1 dB / **16 b** | Folga $+17\text{ dB}$ em OSR 256 (cruza em 512) |
| `ddsm_ef2` (EF2) | 2 | 68,7 dB / **12 b** | 84,9 dB / **14 b** | 97,9 dB / **16 b** | Folga $+18\text{ dB}$ em OSR 256 (cruza em 512) |
| `ddsm_mash111` | 3 | 101,0 dB / **17 b** | 123,1 dB / **20 b** | 144,0 dB / **23 b** | Folga $\sim 9{,}2\text{ dB}$ em OSR 64; **saturado pelo piso `Input 16b` em OSR $\ge 128$** |

---

## 3. Metodologia de Verificação e Instrumentação Espectral

### 3.1 Contrato Único e Verificação Bit a Bit

Para eliminar divergências entre modelo e hardware, os parâmetros de cada bloco existem em um único arquivo `.vh` (`rtl/ddsm*_params.vh`), lido simultaneamente pelo Verilog (`include`), pelos testbenches e pelo golden model Octave (`model/le_params.m`). Todas as quatro arquiteturas passaram em:
- **Linting estático:** Verilator 5.032 (`-Wall`) com **0 avisos e 0 erros**;
- **Verificação bit a bit (Icarus Verilog + cocotb):** 100% de coincidência ciclo a ciclo em senoide nominal ($A=0{,}50$), borda ($A=0{,}90$), rampas full-scale e suítes DC (mais de 1,8 milhão de amostras verificadas nas 4 arquiteturas, além de 4/4 testes PASS em cocotb por arquitetura);
- **Controles negativos obrigatórios:** rejeição no ciclo 0 para arquivo ausente ou cabeçalho incompatível, e detecção exata de inversão deliberada de 1 bit no índice $i = 42$.

### 3.2 Saneamento da Medida de SQNR: Janela Periódica Blackman-Harris

Durante a consolidação, dois artefatos instrumentais de FFT foram identificados e eliminados em [`model/snr_banda.m`](file:///c:/Users/pedro/ufam/CI/Repo%20CI%20Inovador/ddsm-sigma-delta/ddsm-sigma-delta/model/snr_banda.m):
1. **Vazamento de lóbulos laterais da janela de Hann ($-31{,}5\text{ dB}$):** sob alta conformação de ruído (2ª e 3ª ordens em $\text{OSR} \ge 256$), o ruído conformado fora da banda vazava para dentro da banda pelos lóbulos laterais da Hann, comprimindo o SQNR em OSR 512 de `116,02` para `112,61 dB` no CIFB e de `116,79` para `112,67 dB` no EF2.
2. **Erro de janela simétrica ($N-1$) vs. periódica ($N$):** a função `hann(N)` padrão do MATLAB/Octave usa denominador $N-1$ (*symmetric*), quebrando a ortogonalidade em relação à base da DFT de $N$ pontos e criando um piso espúrio de vazamento do próprio tom coerente em $116{,}0\text{ dB}$ (previamente atribuído à rotina de medida).

A substituição pela janela **Blackman-Harris periódica de 4 termos** (denominador $N$, *DFT-even*, lóbulos laterais em $-92\text{ dB}$) associada à exclusão dos bins do tom via `setdiff(bin_banda, bin_tom)` (evitando cancelamento catastrófico IEEE-754) elevou o piso instrumental da rotina para **$> 307\text{ dB}$** (`319,18 dB` em OSR 64).

### 3.3 Separação Metodológica: Modulador vs. Sistema

Para evitar misturar estímulos ou faixas de OSR, a caracterização separa explicitamente duas colunas complementares (Tabela 2 e [`figs/fig20_sqnr_ef2_cifb2_mash111.png`](file:///c:/Users/pedro/ufam/CI/Repo%20CI%20Inovador/ddsm-sigma-delta/ddsm-sigma-delta/figs/fig20_sqnr_ef2_cifb2_mash111.png)):
- **Inclinação da NTF [OSR 16..512] (Entrada Float):** mede o modulador isolado com estímulo senoidal contínuo `u_flt = A*FS*sin(2*pi*K*n/N)` ($A=0{,}50, K=41, N=65.536$). Todas as arquiteturas convergem aos valores teóricos: `8,83` (teo: `9,00`), `14,96` (teo: `15,00`), `15,10` (teo: `15,00`) e `21,11 dB/oitava` (teo: `21,07`, atingindo `163,35 dB` em OSR 512). Na 1ª ordem, o fato de a inclinação permanecer abaixo de $9{,}0$ em OSR baixo (`7,28 dB/oit` em `[16..64]`, subindo para `9,36 dB/oit` em `[32..512]`) mesmo com entrada flutuante comprova comportamento físico real do quantizador de 1 bit (correlação do erro de quantização com o sinal), e não artefato instrumental.
- **SQNR @ OSR=64 (Entrada 16 bits):** mede o sistema completo implementado em RTL (`46,6 / 70,7 / 70,2 / 100,1 dB`), cujo limite superior absoluto é a curva `Input 16b` (`110,2 dB` em OSR 64; `119,8 dB` em OSR 512).

**Tabela 2 — SQNR × OSR ($A=0{,}50\text{ FS}$, $N=65.536$, $K=41$, Blackman-Harris periódica de 4 termos).**

| Curva / Arquitetura | OSR 16 | OSR 32 | **OSR 64** | OSR 128 | OSR 256 | OSR 512 | Inclinação [16..512] |
|---|---:|---:|---:|---:|---:|---:|---:|
| **Piso `Input 16b` ($u/\text{FS}$)** | 104,26 | 107,18 | **110,18** | 112,93 | 116,07 | 119,78 | **3,06 dB/oit** (teo: 3,01) |
| **`ddsm1` (16b / Float)** | 31,85 / 31,63 | 39,01 / 38,46 | **46,60** / 46,19 | 55,03 / 54,64 | 64,88 / 64,47 | 76,66 / 76,13 | **8,83 dB/oit** (Float; teo: 9,00) |
| **`ddsm2` CIFB (16b / Float)** | 40,04 / 40,40 | 55,14 / 54,66 | **70,69** / 70,06 | 85,44 / 85,53 | 98,19 / 99,09 | 116,02 / 115,36 | **14,96 dB/oit** (Float; teo: 15,00) |
| **`ddsm_ef2` EF2 (16b / Float)** | 40,00 / 40,04 | 55,83 / 55,13 | **70,22** / 68,68 | 85,24 / 84,93 | 97,78 / 97,89 | 116,79 / 116,82 | **15,10 dB/oit** (Float; teo: 15,00) |
| **`ddsm_mash111` (16b / Float)** | 58,21 / 58,61 | 80,13 / 79,68 | **100,12** / 100,95 | 112,19 / 123,10 | 116,00 / 144,04 | 119,74 / 163,35 | **21,11 dB/oit** (Float; teo: 21,07) |

---

## 4. Estabilidade, Faixa Útil e Recuperação de Sobrecarga

A estabilidade divide claramente as arquiteturas em dois grupos:

- **Estabilidade incondicional (`ddsm1` e `ddsm_mash111`):** o acumulador de 1ª ordem obedece ao teto analítico $|w| \le \text{FS}\cdot(1 + |x|) \le 2{,}0\,\text{FS} = 65.536\text{ LSB}$ para qualquer entrada em $[-\text{FS}, +\text{FS}-1]$. Como o MASH 1-1-1 cascateia três estágios autônomos de 1ª ordem, todos os três acumuladores de 18 bits operam com 1 bit inteiro de folga ($2{,}0\times$) e zero eventos de saturação ou *windup* em toda a faixa.
- **Estabilidade condicional na 2ª ordem (`ddsm2` CIFB e `ddsm_ef2`):** com quantizador de 1 bit, o estado interno cresce rapidamente próximo a $|x| \to 1$ (no CIFB, $\max|w_2| \approx \text{FS}\cdot(2/(1-|x|)-1)$, divergindo linearmente em $u = -\text{FS}$). Adotou-se a faixa linear especificada $|x| \le 0{,}90$ ($|u| \le 29.491\text{ LSB}$, onde o SQNR fica a até 3 dB do pico de `71,4 dB` em $A=0{,}70$), com saturação preventiva 100% inativa dentro da faixa (0 eventos em senoides, DC e rampas).
- **Diferença crítica na recuperação pós-sobrecarga:** após $2^{18}$ ciclos contínuos em sobrecarga extrema ($\pm\text{FS}$), os integradores IIR do CIFB exigem até **25 ciclos de clock** para desaturar (e até 54 ciclos para retornar ao envelope normal). Na arquitetura **EF2**, como a realimentação de erro é puramente FIR de dois atrasos ($z^{-1}, z^{-2}$), não há *integrator windup* e o circuito recupera a operação nominal em **1 único ciclo de clock** após o retorno da entrada à faixa válida.

---

## 5. Análise de Tons *Idle* com Entrada DC

Sob entrada constante $x = u/\text{FS}$, o laço determinístico de 1ª ordem entra em ciclos-limite de período $P$ (denominador irredutível de $\rho = (1+x)/2$). A caracterização (`docs/tons-idle.md`, `model/snr_banda_dc.m`) demonstrou que:
1. **Frações exatas são silenciosas na banda** ($-221{,}8$ a $-246{,}5\text{ dBFS}$ em $1/8, 1/4, 1/2, 3/4$), pois ciclos curtos concentram toda a energia em raias de alta frequência.
2. **Platôs de tons *idle* surgem na vizinhança** ($x = p/q + \varepsilon$) com meia-largura exata $\text{FS}/(\text{OSR}\cdot P)$ (64 a 512 LSB em OSR 64). Varreduras uniformes grossas (passo $\sim 156\text{ LSB}$) sofrem *aliasing* espacial e subamostram sistematicamente esses platôs — exigindo zooms finos com passo de 4 LSB em torno dos centros racionais ($0, 1/4, 1/3, 1/2, \pm 1$).
3. **Eliminação dos platôs em ordens superiores:** na 1ª ordem, os picos atingem $-39{,}3\text{ dBFS}$ em $x \approx 0$ e $-33{,}2\text{ dBFS}$ junto a $\pm\text{FS}$ ($+20{,}6\text{ dB}$ acima do modelo branco de $-53{,}8\text{ dBFS}$). Nas duas arquiteturas de 2ª ordem (`ddsm2` e `ddsm_ef2`), o acoplamento de segunda ordem dissolve integralmente os platôs internos, reduzindo os picos em **25 a 35 dB** (pior caso na faixa útil de $-68{,}9$ e $-69{,}0\text{ dBFS}$, mediana $-77{,}8\text{ dBFS}$). No **MASH 1-1-1**, os tons *idle* caem para **$-86{,}8\text{ dBFS}$** em $x = 0$ e **$-96{,}3\text{ dBFS}$** nas frações simples (mediana $-92{,}4\text{ dBFS}$, mais de 47 dB abaixo da 1ª ordem).

---

## 6. Caracterização Física em Sky130 HD: Potência Dinâmica Real e Fluxo Pós-Layout

### 6.1 Potência Dinâmica Real (Gate-Level VCD → OpenSTA) e Energia por Conversão

Para eliminar a imprecisão de estimativas estáticas *vectorless*, os quatro netlists pós-síntese Sky130 HD (`sim/sta_out/*_sky130.v`) foram simulados em nível de portas lógicas com Icarus Verilog (`primitives.v` + `sky130_fd_sc_hd.v`, `tb/tb_power_gate.v`, `$dumpvars(2, dut)`), garantindo **100% de cobertura de pinos anotados** (`641 / 1.498 / 1.426 / 2.564` pinos) na leitura nativa `read_vcd` do OpenSTA 2.6.0 (100 MHz, TT, 25 °C, 1,80 V).

Cada arquitetura foi avaliada em três cenários de 65.536 ciclos: (i) **exatamente os mesmos vetores senoidais nominais do SQNR** ($A = 0{,}50\text{ FS}$, $\text{OSR} = 64$, `sim/vetores_*.txt`), amarrando desempenho e consumo ao mesmo estímulo; (ii) entrada DC $u = 0$; e (iii) entrada DC na borda da faixa $u = +0{,}90\text{ FS}$ (`+29.491`). A métrica de eficiência energética foi calculada pela **Energia por Conversão de Nyquist** em $\text{OSR}=64$ ($f_{\text{Nyq}} = f_{\text{clk}} / \text{OSR} = 1{,}5625\text{ MS/s}$): $E_{\text{conv}} = P_{\text{total}} / f_{\text{Nyq}}$.

**Tabela 3 — Potência dinâmica real (OpenSTA 2.6.0 `read_vcd`, 100 MHz, TT, 25 °C, 1,80 V) e energia por conversão.**

| Arquitetura | Pinos Anotados | Vetorless (antigo) | Senoide $A=0{,}50$: Int / Sw / Leak / **Total** | DC $u=0$ | DC $u=+0{,}90\text{ FS}$ | Faixa ($P_{\max}/P_{\min}$) | **$E_{\text{conv}}$ @ OSR=64** |
|---|---:|---:|---|---:|---:|---:|---:|
| **`ddsm1`** | 641 | 0,372 mW | 0,184 / 0,075 / 0,55 nW / **0,259 mW** | 0,124 mW | 0,211 mW | 2,09× | **165,8 pJ/conv** |
| **`ddsm2` (CIFB)** | 1.498 | 1,370 mW | 0,356 / 0,166 / 1,24 nW / **0,522 mW** | 0,272 mW | 0,441 mW | 1,92× | **334,1 pJ/conv** |
| **`ddsm_ef2` (EF2)** | 1.426 | 1,560 mW | 0,356 / 0,149 / 1,23 nW / **0,505 mW** | 0,216 mW | 0,395 mW | 2,34× | **323,2 pJ/conv** |
| **`ddsm_mash111`** | 2.564 | 3,270 mW | 0,562 / 0,284 / 2,22 nW / **0,845 mW** | 0,449 mW | 0,773 mW | 1,88× | **540,8 pJ/conv** |

Os dados da Tabela 3 revelam dois achados importantes:
1. **Superestimação e inversão do modo *vectorless*:** a estimativa *vectorless* anterior superestimava o consumo em $1{,}44\times$ a $3{,}87\times$ (no MASH, $3{,}27$ vs. $0{,}845\text{ mW}$) e invertia a comparação entre as duas arquiteturas de 2ª ordem. Com atividade real de chaveamento, **o EF2 consome menos que o CIFB nos três regimes**: $-3{,}3\%$ na senoide nominal ($0{,}505$ vs. $0{,}522\text{ mW}$), $-20{,}6\%$ em DC $u=0$ e $-10{,}4\%$ em DC $u=+0{,}90\text{ FS}$.
2. **Modulação de consumo pela atividade do sinal:** em todas as quatro arquiteturas vale $P(u=0) < P(u=+0{,}90\text{ FS}) < P(\text{senoide})$, com variação de $1{,}88\times$ a $2{,}34\times$. Em $u=0$, os bits menos significativos permanecem estáticos; em $u=+29.491$ (ímpar), os acumuladores chaveiam integralmente mas a porta `din` permanece fixa; na senoide, tanto `din` quanto os acumuladores chaveiam a cada ciclo.

### 6.2 Fluxo Físico Completo Pós-Roteamento (OpenLane v2.3.10)

As quatro arquiteturas foram levadas ao layout completo (síntese, floorplan, PDN, posicionamento, CTS, roteamento em `met1`–`met4`, extração de parasitas SPEF, STA multi-corner, Magic DRC, Netgen LVS e verificação de antena) usando **exatamente a mesma configuração** documentada em [`openlane/common_config.json`](file:///c:/Users/pedro/ufam/CI/Repo%20CI%20Inovador/ddsm-sigma-delta/ddsm-sigma-delta/openlane/common_config.json): `PDK = sky130A`, `STD_CELL_LIBRARY = sky130_fd_sc_hd`, `CLOCK_PERIOD = 10.0 ns` (100 MHz), `FP_SIZING = relative`, `FP_CORE_UTIL = 40%`, `FP_ASPECT_RATIO = 1.0`, `PL_TARGET_DENSITY_PCT = 55%`, `RT_MAX_LAYER = met4`, `FP_PDN_MULTILAYER = false`.

**Tabela 4 — Caracterização física pós-layout (OpenLane v2.3.10, Sky130 HD, configuração idêntica, SPEF).**

| Métrica | `ddsm1` (1ª) | `ddsm2` (CIFB) | `ddsm_ef2` (EF2) | `ddsm_mash111` (3ª) |
|---|---:|---:|---:|---:|
| **Área Síntese (Standard-Cells)** | 1.447,6 µm² (169 cél.) | 3.593,0 µm² (398 cél.) | **3.361,8 µm² (−6,4%)** (385 cél.) | 5.353,9 µm² (660 cél.) |
| **Área de Core Pós-Layout** | **5.439,0 µm²** | 11.861,4 µm² (2,18×) | **11.272,1 µm² (−5,0% vs CIFB)** | 19.590,0 µm² (3,60×) |
| **Área de Die Pós-Layout** | 8.186,9 µm² | 15.706,5 µm² | 15.072,0 µm² | 24.826,4 µm² |
| **Utilização Final (%)** | 37,75% | 38,16% | 39,69% | 37,60% |
| **Comprimento Total de Fios (WL)** | 3.955 µm | 9.515 µm | **8.077 µm (−15,1% vs CIFB)** | 15.526 µm (3,93×) |
| **$f_{\max}$ Síntese Isolada (antigo)** | 145,3 MHz\* | 170,1 MHz\* | 120,0 MHz\* | 168,6 MHz\* |
| **$f_{\max}$ Pós-Layout (TT, 25 °C, 1,80 V)** | **188,2 MHz** (slack +4,686 ns) | 173,7 MHz (+4,245 ns) | 157,7 MHz (+3,658 ns) | 172,7 MHz (+4,208 ns) |
| **$f_{\max}$ Pós-Layout (SS, 100 °C, 1,60 V)** | **116,3 MHz** (+1,405 ns) | 103,4 MHz (+0,328 ns) | 96,4 MHz (−0,370 ns) | 102,3 MHz (+0,223 ns) |
| **Caminho Crítico Pós-Layout (TT)** | `din[2]→_382_` (15 est., 3,31 ns) | `din[7]→_845_` (16 est., 3,75 ns) | `din[3]→_745_` (19 est., 4,41 ns) | `din[5]→_1451_` (13 est., 3,87 ns) |
| **Magic DRC / Netgen LVS / Antenna** | **0 / 0 / 0** | **0 / 0 / 0** | **0 / 0 / 0** | **0 / 0 / 0** |

*\*Nota sobre a resolução da inversão de $f_{\max}$:* Na síntese isolada anterior (Yosys 0.52 sem *resizer*), o MASH (`168,6 MHz`) parecia mais rápido que a 1ª ordem isolada (`145,3 MHz`), apesar de conter três instâncias da 1ª ordem — um artefato causado por uma porta `nor4_1` de alto fanout no `ddsm1`. No fluxo físico completo OpenLane v2.3.10 (que executa *timing-driven placement*, *resizer*, CTS e extração SPEF, incluindo `2,0 ns` de *input external delay* no SDC padrão), **a inversão desaparece completamente**: `ddsm1` lidera com **188,2 MHz** (TT) / **116,3 MHz** (SS), seguido por `ddsm2` (**173,7 MHz**), `ddsm_mash111` (**172,7 MHz**, penalizado pelo fanout e por $3{,}93\times$ mais fio) e `ddsm_ef2` (**157,7 MHz**, refletindo seus 19 estágios lógicos no laço FIR com saturação — única arquitetura que não fecha 100 MHz no pior caso SS sob 2,0 ns de atraso externo, ficando em 96,4 MHz).

---

## 7. Discussão Comparativa e Trabalhos Futuros

### 7.1 Síntese Comparativa das Quatro Arquiteturas

**Tabela 5 — Matriz consolidada final (fonte única: [`results/caracterizacao.yml`](file:///c:/Users/pedro/ufam/CI/Repo%20CI%20Inovador/ddsm-sigma-delta/ddsm-sigma-delta/results/caracterizacao.yml)).**

| Arquitetura | Saída | Inclinação NTF [16..512] (Float) | SQNR @ OSR=64 (16 bits) | Área Core Pós-Layout | $f_{\max}$ Pós-Layout (TT / SS) | Potência VCD @ 100 MHz | $E_{\text{conv}}$ @ OSR=64 | Recuperação Sobrecarga | DRC / LVS |
|---|---|:---:|---|---:|:---:|---:|---:|:---:|:---:|
| **Piso `Input 16b`** | 16b | 3,06 dB/oit | 110,2 dB (teto) | — | — | — | — | — | — |
| **1ª Ordem (`ddsm1`)** | 1 bit | 8,83 dB/oit | 46,6 dB (7,4 b) | **5.439,0 µm²** | **188,2 / 116,3 MHz** | **0,259 mW** | **165,8 pJ/conv** | Incond. (0) | 0 / 0 |
| **2ª Ordem CIFB (`ddsm2`)** | 1 bit | 14,96 dB/oit | 70,7 dB (11,4 b) | 11.861,4 µm² | 173,7 / 103,4 MHz | 0,522 mW | 334,1 pJ/conv | ≤ 25 ciclos | 0 / 0 |
| **2ª Ordem EF (`ddsm_ef2`)** | 1 bit | 15,10 dB/oit | 70,2 dB (11,4 b) | 11.272,1 µm² | 157,7 / 96,4 MHz | 0,505 mW | 323,2 pJ/conv | **1 ciclo** | 0 / 0 |
| **3ª Ordem MASH 1-1-1** | **4 bits** | **21,11 dB/oit** | **100,1 dB (16,3 b)**\* | 19.590,0 µm² | 172,7 / 102,3 MHz | 0,845 mW | 540,8 pJ/conv | Incond. (0) | 0 / 0 |

*\*Saída multi-nível de 4 bits / 8 níveis (não 1 bit): desloca custo de decimação e filtragem para fora do bloco medido.*

- **Quando escolher `ddsm1`:** aplicações de baixíssima área e energia ($\le 7{,}4\text{ ENOB}$ em OSR 64) que tolerem tons *idle* sob DC ou operem sem entrada estacionária próxima a frações simples.
- **Quando escolher `ddsm_ef2` vs. `ddsm2` (CIFB):** para aplicações de saída estritamente de 1 bit ($\sim 11{,}4\text{ ENOB}$ em OSR 64, sem platôs de tons *idle*), o **EF2 domina o CIFB em área ($-5{,}0\%$ core), roteabilidade ($-15{,}1\%$ fio), energia ($-3{,}3\%$ na senoide, $-20{,}6\%$ em DC $u=0$) e robustez contra sobrecarga (desaturação em 1 ciclo vs. 25 ciclos)**. O CIFB permanece preferível apenas quando o requisito de frequência no pior caso (SS) ultrapassa os 96,4 MHz do EF2.
- **Quando escolher `ddsm_mash111`:** aplicações que exigem resolução de áudio/instrumentação ($> 16\text{ ENOB}$ em OSR 64) com estabilidade incondicional e ausência total de tons *idle* ($<-86{,}8\text{ dBFS}$). Para operar em $\text{OSR} \ge 128$, contudo, a regra de $W_{\text{IN},\min}$ obriga a expandir a entrada para 20 bits (OSR 128) ou 23 bits (OSR 256).

### 7.2 Ressalva Metodológica e Trabalhos Futuros: Custo do Filtro de Decimação do MASH

Embora a Tabela 5 mostre o MASH 1-1-1 atingindo $+29{,}4\text{ dB}$ (+4,9 bits efetivos) sobre a 2ª ordem por apenas $1{,}65\times$ a área de core e $1{,}62\times$ a energia do CIFB, **essa comparação subestima o custo sistêmico real do MASH**. Diferentemente de `ddsm1`, `ddsm2` e `ddsm_ef2` — cujas saídas de 1 bit permitem filtragem analógica direta por um simples filtro passa-baixas RC ou decimação digital com acumuladores mínimos —, a saída do MASH 1-1-1 possui **4 bits com sinal (8 níveis ímpares em $[-7, +7]$)**.

Em uma cadeia completa, essa interface multi-nível desloca complexidade para fora do bloco medido: em domínio analógico exige um DAC de 8 níveis com *Dynamic Element Matching* (DEM) para evitar degradação por não linearidade de elementos; em domínio puramente digital exige um **filtro de decimação de 4ª ordem (ex.: CIC / $\text{sinc}^4$ ou $\text{sinc}^3$ multi-bit)** capaz de suportar entrada de 4 bits sem *overflow* nos integradores de alta taxa. Como trabalho futuro imediato, recomenda-se projetar e levar ao layout em Sky130 o par completo **Modulador + Filtro de Decimação CIC ($\text{sinc}^{L+1}$)** para as quatro arquiteturas, além de explorar uma topologia de 3ª ordem de laço único de 1 bit (CIFB-3) para isolar o custo puro da saída multi-nível frente ao aumento de ordem.

---

## 8. Reprodutibilidade

Todos os artefatos necessários para reproduzir integralmente este estudo estão versionados no repositório:
- **Fonte única de métricas:** [`results/caracterizacao.yml`](file:///c:/Users/pedro/ufam/CI/Repo%20CI%20Inovador/ddsm-sigma-delta/ddsm-sigma-delta/results/caracterizacao.yml)
- **Modelos e análises espectrais:** `model/snr_banda.m`, `model/calc_slopes.m`, `model/ddsm*.m`
- **RTL e testbenches:** `rtl/ddsm*.v`, `tb/tb_ddsm*.v`, `tb/tb_power_gate.v`
- **Potência dinâmica VCD → OpenSTA:** `scripts/run_sta_all_power.sh`, `scripts/run_sta_power.tcl`, relatórios em `results/power/`
- **Fluxo físico OpenLane v2.3.10:** `openlane/common_config.json`, `openlane/*/config.json`, `scripts/run_openlane_all.sh`, `scripts/extract_openlane_metrics.py`, relatórios em `results/openlane/`
