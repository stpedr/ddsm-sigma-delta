# DDSM de 2ª Ordem, Error-Feedback (EF2)

Registro técnico do modulador Delta-Sigma Digital de 2ª ordem com arquitetura
Error-Feedback (EF2) e da comparação com a topologia CIFB (`ddsm2`), com a
1ª ordem (`ddsm1`) e com a 3ª ordem MASH 1-1-1 (`ddsm_mash111`).
Os contratos das demais arquiteturas permanecem rigorosamente congelados.

| Etapa | Situação |
|---|---|
| 1. Estrutura, equações de diferenças e NTF | Concluída (seção 1) |
| 2. Modelo em ponto fixo, contrato `rtl/ddsm_ef2_params.vh` | Concluída (seção 2); contrato congelado |
| 3. Campanha de estabilidade, excursão e desaturação | Concluída (seção 3); modelo saturado validado |
| 4. RTL (`ddsm_ef2.v`), testbenches e cocotb | Concluída (seção 4); bit a bit 100% aprovado |
| 5. Caracterização comparativa das 4 arquiteturas | Concluída (seção 5) |

---

## 1. Estrutura, Equações de Diferenças e NTF

### Estrutura Error-Feedback

Diferente da estrutura CIFB baseada em integradores no caminho direto, a
arquitetura Error-Feedback quantiza diretamente a entrada combinada com um
filtro FIR de realimentação que opera apenas sobre o erro de quantização
$e[n] = y_{fb}[n] - v[n]$:

```
v[n]   = u[n] - 2·e[n-1] + e[n-2]
y[n]   = (v[n] >= 0)
yfb[n] = +FS se y[n]=1 senão -FS
e[n]   = yfb[n] - v[n]
```

### Funções de Transferência no Domínio Z

Considerando o erro aditivo $e[n]$:
$$Y(z) = V(z) + E(z)$$
$$V(z) = U(z) - (2z^{-1} - z^{-2}) E(z)$$
Substituindo $V(z)$ em $Y(z)$:
$$Y(z) = U(z) + [1 - (2z^{-1} - z^{-2})] E(z) = U(z) + (1 - z^{-1})^2 E(z)$$

Portanto:
- **Função de Transferência de Sinal (STF)**: $\text{STF}(z) = 1$ (ou $z^{-1}$ com a saída registrada).
- **Função de Transferência de Ruído (NTF)**: $\text{NTF}(z) = (1 - z^{-1})^2$.
- **Declive espectral**: 40 dB/década (idêntico ao CIFB de 2ª ordem).
- **Aumento de SQNR**: 15 dB/oitava de OSR ($5 \times 3$ dB).
- **Coeficientes exatos potências de 2**: O filtro FIR usa multiplicadores $2$ e $1$, implementados puramente via *shift* de fios no RTL, sem qualquer erro de truncamento de coeficientes.

---

## 2. Contrato `rtl/ddsm_ef2_params.vh`

O contrato é independente e isolado das outras arquiteturas:

| Parâmetro | Valor | Descrição |
|---|---|---|
| `DDSM_EF2_W_IN` | 16 | Largura da entrada com sinal ($FS = 2^{15} = 32768$) |
| `DDSM_EF2_W_E` | 21 | Largura dos registradores de erro $e[n]$ ($\pm 32 \cdot FS$) |
| `DDSM_EF2_SAT` | 1 | Saturação preventiva nos registradores de erro |
| `DDSM_EF2_FAIXA_PERMIL` | 900 | Faixa de entrada recomendada: $|u| \le 0,900 \cdot FS$ ($|u| \le 29491$) |

---

## 3. Estabilidade, Excursão e Recuperação de Saturação

### Excursão dos Estados Internos

Sob a faixa recomendada $|u| \le 0,90 \cdot FS$:
- $\max|v| = 15,24 \cdot FS = 499\,339$ LSB.
- $\max|e| = 16,24 \cdot FS = 532\,106$ LSB.
- A faixa dinâmica de $W_E = 21$ bits é $[-1\,048\,576, +1\,048\,575]$ ($\pm 32 \cdot FS$).
- **Fator de segurança**: $1\,048\,576 / 532\,106 \approx 1,97\times$ (~1 bit inteiro de folga).
- **Saturações**: 0 ocorrências em regime senoidal e DC na faixa linear.

### Recuperação de Sobrecarga (Desaturação)

- Em moduladores CIFB, integradores IIR acumulam erro (*integrator windup*), exigindo até **25 ciclos** de clock para retornar à operação normal após sobrecarga.
- No EF2, o filtro de erro é **puramente FIR de 2 atrasos** ($z^{-1}$ e $z^{-2}$). Logo que a entrada retorna à faixa válida, a memória do erro anterior é eliminada em **1 único ciclo de clock**!

---

## 4. RTL e Verificação Bit a Bit

### Implementação Verilog (`rtl/ddsm_ef2.v`)

- Entrada: `clk`, `rst_n` (síncrono, ativo baixo), `en`, `signed [W_IN-1:0] din`.
- Saída: `dout` (1 bit PDM registrado), `ovf` (flag de saturação).
- Aritmética totalmente em complemento de dois com extensão de sinal explícita.
- **Verilator lint**: 0 warnings sob `-Wall`.

### Suíte de Testes Bit a Bit (`tb/tb_ddsm_ef2.v`)

Comparação exata ciclo a ciclo contra os 10 vetores de referência gerados pelo golden model Octave (`model/gera_vetores_ef2.m`):
1. `vetores_ef2.txt` (Senoide nominal $A=0,50$, OSR=64, $N=65536$): **0 divergências**.
2. `vetores_ef2_a09.txt` (Senoide na borda $A=0,90$, OSR=64, $N=65536$): **0 divergências**.
3. `vetores_ef2_rampa.txt` (Rampa dinâmica em toda a faixa): **0 divergências**.
4. Vetores DC: $0$, $\pm 16384$, $\pm 29491$, $+32767$, $-32768$: **0 divergências** em todos os casos.
- **Total verificado**: 655.360 amostras com **0 divergências**.

### Cocotb (`tb/test_ddsm_ef2.py`)
- Testes automatizados com Icarus Verilog: 4/4 PASS (Reset, Senoide, Rampa, Modelo Dourado Python dinâmico com sobrecarga e recuperação).

### Controles Negativos
- Arquivo inexistente: detectado e rejeitado em $t=0$.
- Cabeçalho incompatível ($W_E=22$): detectado e rejeitado em $t=0$.
- Inversão deliberada no índice $i=42$: detectada exatamente em $i=42$.

---

## 5. Comparativo Síntese e Desempenho (Triplicata de 2ª Ordem)

Comparativo entre as 4 arquiteturas sob a mesma tecnologia (SkyWater Sky130 HD) e estímulos padronizados ($A=0,50$, $OSR=64$, $N=65536$, janela Blackman-Harris de 4 termos com $-92\text{ dB}$ de lóbulos laterais eliminando vazamento espectral):

| Métrica | Piso `Input 16b` ($u/\text{FS}$) | 1ª Ordem (`ddsm1`) | 2ª Ordem CIFB (`ddsm2`) | 2ª Ordem EF (`ddsm_ef2`) | 3ª Ordem MASH (`ddsm_mash111`) |
|---|---|---|---|---|---|
| **NTF** | $1$ (unshaped) | $(1 - z^{-1})$ | $(1 - z^{-1})^2$ | $(1 - z^{-1})^2$ | $(1 - z^{-1})^3$ |
| **Declive PSD** | 0 dB/década (branco) | 20 dB/década | 40 dB/década | 40 dB/década | 60 dB/década |
| **Inclinação da NTF [OSR 16..512] (Entrada Float)** | **3,06 dB/oitava** (teo: 3,01) | **8,83 dB/oitava** (teo: 9,00)\*\* | **14,96 dB/oitava** (teo: 15,00) | **15,10 dB/oitava** (teo: 15,00) | **21,11 dB/oitava** (teo: 21,07) |
| **SQNR @ OSR=64 (Entrada 16 bits)** | **110,2 dB** | 46,6 dB (7,4 bits) | 70,7 dB (11,4 bits) | **70,2 dB (11,4 bits)** | **100,1 dB (16,3 bits) [Saída multi-nível de 4 bits / 8 níveis, não 1 bit: desloca custo de decimação e filtragem para fora do bloco medido]** |
| **SQNR @ OSR=256 (Entrada 16 bits)** | **116,1 dB** | 64,9 dB (10,5 bits) | 98,2 dB (16,0 bits) | **97,8 dB (16,0 bits)** | **116,0 dB (limitado por `Input 16b`; 144,0 dB Float)** |
| **SQNR @ OSR=512 (Entrada 16 bits)** | **119,8 dB** | 76,7 dB (12,4 bits) | 116,0 dB (19,0 bits) | **116,8 dB (19,1 bits)** | **119,7 dB (limitado por `Input 16b`; 163,4 dB Float)** |
| **Células / Área Síntese (Sky130 HD)** | — | 169 / 1.447,6 µm² | 398 / 3.593,0 µm² | **385 / 3.361,8 µm² (−6,4%)** | 660 / 5.353,9 µm² |
| **Área de Core Pós-Layout (OpenLane)** | — | 5.439,0 µm² (37,8%) | 11.861,4 µm² (38,2%) | **11.272,1 µm² (39,7%, −5,0%)** | 19.590,0 µm² (37,6%) |
| **Wirelength Pós-Layout** | — | 3.955 µm | 9.515 µm | **8.077 µm (−15,1%)** | 15.526 µm |
| **$f_{\max}$ Síntese (isolada)** | — | 145,3 MHz\* | 170,1 MHz\* | 120,0 MHz\* | 168,6 MHz\* |
| **$f_{\max}$ Pós-Layout (SPEF, TT / SS)** | — | **188,2 / 116,3 MHz** | 173,7 / 103,4 MHz | 157,7 / 96,4 MHz | 172,7 / 102,3 MHz |
| **Potência Dinâmica VCD @ 100 MHz (Senoide)** | — | 0,259 mW (DC: 0,124–0,211) | 0,522 mW (DC: 0,272–0,441) | **0,505 mW (−3,3%; DC: 0,216–0,395)** | 0,845 mW (DC: 0,449–0,773) |
| **Energia / Conversão Nyquist (OSR=64)** | — | 165,8 pJ/conv | 334,1 pJ/conv | **323,2 pJ/conv (−3,3%)** | 540,8 pJ/conv |
| **DRC / LVS / Antenna (OpenLane)** | — | **0 / 0 / 0** | **0 / 0 / 0** | **0 / 0 / 0** | **0 / 0 / 0** |
| **Flip-Flops** | — | 20 | 42 | **44** | 64 |
| **Tempo Desaturação**| — | 0 ciclos | ~25 ciclos | **1 ciclo** | 0 ciclos (incondicional) |
| **Saída** | — | 1 bit | 1 bit | 1 bit | 4 bits (8 níveis) |

\*: *A inversão de velocidade observada na síntese isolada (MASH 168,6 MHz vs `ddsm1` 145,3 MHz) era um artefato de mapeamento combinacional do ABC (`nor4_1` no `ddsm1`). Pós-layout em OpenLane v2.3.10 com configuração idêntica e extração SPEF (incluindo 2,0 ns de atraso externo de entrada), a inversão desaparece completamente: `ddsm1` lidera com **188,2 MHz** (SS: 116,3 MHz), seguido de `ddsm2` (173,7 MHz), `ddsm_mash111` (172,7 MHz) e `ddsm_ef2` (157,7 MHz).*  
\*\*: *A coluna "Inclinação da NTF [OSR 16..512] (Entrada Float)" mede a conformação intrínseca do modulador com estímulo contínuo `u_flt = A*FS*sin(...)`, enquanto a coluna "SQNR @ OSR=64 (Entrada 16 bits)" mede o sistema completo com entrada quantizada em 16 bits. Na 1ª ordem, a inclinação de 8,83 dB/oitava (7,28 dB/oit em OSR [16..64]) mesmo com entrada float é comportamento físico real do modulador (correlação do erro de 1 bit com o sinal em OSR baixo). Com a janela Blackman-Harris periódica (denominador N), os valores em OSR=512 do CIFB e do EF2 subiram de 112,61 e 112,67 dB (sob `hann(N)` simétrica) para **116,02 dB** e **116,79 dB**.*  
*Potência Dinâmica Real: Medida via simulação gate-level Sky130 HD (`tb/tb_power_gate.v`, 100% de pinos anotados) → OpenSTA 2.6.0 (`read_vcd`) a 100 MHz, TT, 25 °C, 1,80 V, usando exatamente os mesmos vetores senoidais do SQNR ($A=0{,}50\text{ FS}$, $\text{OSR}=64$, $N=65.536$). Com atividade real de chaveamento, o EF2 consome menos que o CIFB nos três regimes (−3,3% na senoide, −20,6% em DC $u=0$ e −10,4% em DC $u=+0{,}90\text{ FS}$), corrigindo a inversão espúria das estimativas vectorless anteriores (arquivadas em `results/caracterizacao.yml`).*

### Conclusão Técnica

A arquitetura Error-Feedback de 2ª ordem (`ddsm_ef2`) comprova-se uma alternativa de altíssima eficiência em relação ao CIFB clássico:
- Mantém rigorosamente o mesmo desempenho espectral (70,2 dB SQNR, 11,4 ENOB e 40 dB/década), com inclinação intrínseca da NTF de 15,10 dB/oitava em OSR [16..512].
- **Redução física de área de 6,4% na síntese e 5,0% no core pós-layout** em relação ao CIFB (11.272,1 vs 11.861,4 µm²), com **−15,1% de wirelength** (8.077 vs 9.515 µm) e **−3,3% a −20,6% de potência dinâmica real** (0,505 vs 0,522 mW na senoide; 323,2 vs 334,1 pJ/conv).
- **Elimina o risco de windup prolongado**, recuperando-se em 1 único ciclo de clock por ausência de acúmulo IIR na malha de realimentação de erro.
- **Compromisso de timing:** possui o caminho combinacional mais profundo (19 estágios pós-layout, 157,7 MHz TT / 96,4 MHz SS), contra 173,7 MHz TT / 103,4 MHz SS do CIFB.
